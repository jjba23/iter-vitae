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
  #:use-module (ice-9 textual-ports)
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-13)
  #:use-module (olive-css tree-shaking)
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

(define (spec)
  (veritas-run stylesheet-suite))
