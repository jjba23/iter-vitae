;; iter-vitae - a CV in one file, from one Scheme file
;;
;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;;; Commentary:
;;;
;;; The stylesheets the themes embed, and whether they are the pruned ones.
;;;
;;; A theme inlines its sheet into the page it renders, so the sheet is part of
;;; every generated CV: a stylesheet left as Olive CSS generates it is two
;;; megabytes inside one HTML file.  `maak olive-css' fetches the release sheets
;;; and prunes them to the classes the themes and the renderer name, and the
;;; files are checked in because a render reads them -- so they are also files
;;; that can be forgotten, which is what this suite is here to notice.
;;;
;;;
;;; Code:

(define-module (veritas unit iter-vitae stylesheet-spec)
  #:use-module (veritas veritas)
  #:use-module (ice-9 ftw)
  #:use-module (ice-9 regex)
  #:use-module (ice-9 format)
  #:use-module (ice-9 textual-ports)
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-13)
  #:use-module (iter-vitae html)
  #:use-module (olive-css tree-shaking)
  #:use-module (veritas support)
  #:export (spec))

;;; The sheets the themes embed, and the file each one is written to.
(define stylesheets
  '("resources/css/iter-vitae.olive.min.css"
    "resources/css/fatum.olive.min.css"))

(define (read-sheet path)
  (call-with-input-file path
    get-string-all))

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

(define scanned
  (parameterize ((scan-mode 'scheme))
    (scan-used-classes "src")))

(define stylesheet-suite
  (suite "The stylesheets the themes embed"
         (test "every sheet is the pruned one"
               (for-each (lambda (path)
                           (let ((sheet (read-sheet path)))
                             (assert-true (< (string-length sheet) 200000)
                                          #:name (format #f "~a is kilobytes, not megabytes"
                                                         path))
                             (assert-true (> (string-length sheet) 1000)
                                          #:name (format #f "~a is a stylesheet" path))))
                         stylesheets))
         (test "a sheet answers for the classes a theme asks for"
               (let ((sheet (read-sheet (car stylesheets))))
                 (assert-true (defines-class? sheet "flex")
                              #:name "the layout a CV is built with")
                 (assert-true (> (length scanned) 100)
                              #:name "the themes name a few hundred classes")))))

;;; ---------------------------------------------------------------------------
;;; Every class a page carries is a rule the page paints
;;;
;;; Pruning is only safe while a theme names classes the sheets actually
;;; define: a class no sheet has - `md:shadow-2xl', `border-t-onyx-300',
;;; `break-words' - paints nothing, and the loss is invisible until someone
;;; looks at the page.  The pruned sheet keeps exactly the rules the scan
;;; reaches, so this is what notices a theme that asks for a rule that does
;;; not exist: the rendered page is checked against the CSS it carries.
;;; ---------------------------------------------------------------------------

(define rendered-themes
  '(ats ef-cyprus fatum fundamental lapis))

;; The Phosphor icon sheet is linked from the head of the visual themes rather
;; than inlined, so its classes are the one name a page may carry without
;; defining it.
(define (external-class? class)
  (or (string=? class "ph")
      (string-prefix? "ph-" class)))

(define (style-blocks html)
  "Return two values: the CSS every `style' block of HTML holds, and the page
without those blocks."
  (let loop
    ((rest html)
     (css "")
     (markup ""))
    (let ((open (string-contains rest "<style")))
      (if (not open)
          (values css (string-append markup rest))
          (let ((after-open (string-contains rest ">" open)))
            (let ((close (and after-open
                              (string-contains rest "</style>" after-open))))
              (if (not close)
                  (values css (string-append markup rest))
                  (loop (substring rest
                                   (+ close 8))
                        (string-append css
                                       (substring rest (+ after-open 1) close))
                        (string-append markup (substring rest 0 open))))))))))

(define (class-names markup)
  "The class tokens the elements of MARKUP carry, in order and once each."
  (let ((attribute (make-regexp "class=\"([^\"]*)\"")))
    (let loop
      ((from 0)
       (names '()))
      (let ((match (regexp-exec attribute markup from)))
        (if (not match)
            (delete-duplicates (reverse names))
            (loop (match:end match 0)
                  (append (reverse (string-split (match:substring match 1)
                                                 #\space))
                          names)))))))

;; A utility class is a selector with its `:' and `/' escaped, so
;; `md:shadow-2xl' is written `.md\:shadow-2xl' in the sheet.
(define (selector-name class)
  (list->string
   (append-map (lambda (character)
                 (if (memv character '(#\: #\/))
                     (list #\\ character)
                     (list character)))
               (string->list class))))

(define (paints? css class)
  "True when CSS selects on CLASS, in a rule or in a state of one."
  (let ((name (selector-name class)))
    (let loop
      ((from 0))
      (let ((at (string-contains css (string-append "." name) from)))
        (cond
          ((not at)
           #f)
          ((let ((after (+ at 1 (string-length name))))
             (or (>= after (string-length css))
                 (memv (string-ref css after)
                       '(#\{ #\: #\, #\space #\> #\~ #\.))))
           #t)
          (else (loop (+ at 1))))))))

(define paint-suite
  (suite "the classes a page carries are painted"
         (test "no theme names a class its stylesheet does not define"
               (for-each (lambda (theme)
                           (let ((html (iter-vitae-curriculum-page
                                        #:locale 'en
                                        #:resources "resources"
                                        #:persona (with-theme rich-persona
                                                             theme))))
                             (call-with-values (lambda ()
                                                 (style-blocks html))
                                               (lambda (css markup)
                                                 (for-each
                                                  (lambda (class)
                                                    (assert-true
                                                     (or (external-class? class)
                                                         (paints? css class))
                                                     #:name (format #f "~a names ~a, which its stylesheet defines"
                                                                    theme
                                                                    class)))
                                                  (class-names markup))))))
                         rendered-themes))))

(define (spec)
  (veritas-run stylesheet-suite paint-suite))
