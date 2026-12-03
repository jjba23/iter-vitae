;;; iter-vitae - a CV in one file, from one Scheme file
;;;
;;; SPDX-License-Identifier: MIT
;;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;;; Commentary:
;;;
;;; Prune the two Olive CSS stylesheets this project embeds down to the classes
;;; the themes and the renderer name.
;;;
;;; Both sheets are *inlined* into every CV a theme renders, so what they weigh
;;; is what each generated page weighs: the framework's full file is two
;;; megabytes of rules for the few hundred a CV asks for.  `maak olive-css'
;;; fetches the release sheets and then runs this, inside the pinned shell:
;;;
;;;   guile -L ./src resources/olive-css/prune.scm
;;;
;;; The classes are written in SXML by the themes and handed to `mk-class' as
;;; quoted lists, so the scan reads `src' with the `scheme' mode -- one scan, and
;;; both sheets are pruned from it: a theme takes the sheet it names, and the
;;; classes the other theme names are a handful of rules, not a second scan.
;;;
;;;
;;; Code:

(use-modules (ice-9 format)
             (ice-9 ftw)
             (ice-9 textual-ports)
             (srfi srfi-1)
             (srfi srfi-13)
             (olive-css tree-shaking))

;;; The sheets the Olive CSS release ships, as `maak olive-css' fetched them,
;;; and the files the themes embed.
(define sheets
  '(("iter-vitae" "/tmp/iter-vitae.olive.full.css"
     "resources/css/iter-vitae.olive.min.css")
    ("fatum" "/tmp/fatum.olive.full.css"
     "resources/css/fatum.olive.min.css")))

;;; The directories the classes are written in.
(define scan-directories
  '("src"))

(define (scanned-classes)
  "The classes the themes and the renderer name, escaped as CSS spells them."
  (delete-duplicates (append-map (lambda (directory)
                                   (parameterize ((scan-mode 'scheme))
                                     (scan-used-classes directory)))
                                 scan-directories)))

(define (defines-class? sheet class)
  "True when SHEET selects on CLASS, in a rule or in a state of one."
  (let loop
    ((from 0))
    (let ((at (string-contains sheet (string-append "." class) from)))
      (cond
        ((not at)
         #f)
        ((let ((after (+ at 1 (string-length class))))
           (or (>= after (string-length sheet))
             (memv (string-ref sheet after)
                   '(#\{ #\: #\, #\space #\newline #\tab #\> #\~))))
         #t)
        (else (loop (+ at 1)))))))

(define (without-opacity-step class)
  "CLASS without the `/<step>' it carries, or CLASS itself when it has none."
  (let ((slash (string-rindex class #\/)))
    (cond
      ((not slash)
       class)
      ((and (> slash 0)
         (char=? (string-ref class (- slash 1)) #\\))
       (substring class 0 (- slash 1)))
      (else (substring class 0 slash)))))

(define classes (scanned-classes))

(define (prune! shipped target)
  "Write TARGET, SHIPPED pruned to CLASSES, and return what the prune reports."
  (parameterize ((artifact-path "resources")
                 (scan-mode 'manifest)
                 (preserved-classes (map unescape-class-name classes))
                 (base-stylesheet-path shipped)
                 (output-css-target target))
    (tree-shake)))

(for-each (lambda (sheet)
            (let* ((name (car sheet))
                   (shipped (cadr sheet))
                   (target (caddr sheet))
                   (result (prune! shipped target)))
              (format #t "olive-css: ~a: ~a classes, ~a -> ~a bytes~%"
                      name
                      (assoc-ref result 'used-classes)
                      (assoc-ref result 'input-bytes)
                      (assoc-ref result 'output-bytes))))
          sheets)

;; A class that asks for an opacity step the framework does not generate paints
;; nothing, so the build says which one and fails; the sheets are written.
(define steps
  (let ((sheet (call-with-input-file (cadr (car sheets))
                                     get-string-all)))
    (filter (lambda (class)
              (and (string-index class #\/)
                (defines-class? sheet (without-opacity-step class))
                (not (defines-class? sheet class))))
            classes)))

(unless (null? steps)
  (format (current-error-port)
          "olive-css: ~a class(es) ask for an opacity step no stylesheet has: ~a~%"
          (length steps)
          (string-join (sort steps string<?) " "))
  (format (current-error-port)
          "olive-css: the steps are 1, 5, 10, 25, 50, 75, 90 and 95~%")
  (exit 1))
