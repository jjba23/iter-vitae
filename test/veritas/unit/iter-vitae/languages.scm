;; iter-vitae
;;
;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;; How the language proficiency is displayed.  The visual themes print a
;; reading / speaking / writing table by default, and a persona that sets
;; `language-proficiency-style' to `list' gets one line per language instead.

(define-module (veritas unit iter-vitae languages)
  #:declarative? #t
  #:use-module (veritas veritas)
  #:use-module (srfi srfi-1)
  #:use-module (iter-vitae html)
  #:use-module (iter-vitae text)
  #:use-module (veritas support)
  #:export (spec))

(define test-resources (make-resources (make-temp-dir)))

(define* (page persona theme #:key (locale 'en))
  (iter-vitae-curriculum-page #:locale locale
                              #:resources test-resources
                              #:persona (with-theme persona theme)))

(define (visual-themes)
  '(ef-cyprus fatum lapis fundamental))

;; The fixture's levels differ per skill: English is 5/3/5 and Dutch 3/3/2.
(define list-persona
  (acons 'language-proficiency-style 'list rich-persona))

(define (expect-table persona)
  (for-each (lambda (theme)
              (let ((html (page persona theme)))
                (expect-contains html ">Reading<" "reading column")
                (expect-contains html ">Speaking<" "speaking column")
                (expect-contains html ">Writing<" "writing column")))
            (visual-themes)))

(define (expect-list persona)
  (for-each
   (lambda (theme)
     (let ((html (page persona theme)))
       (expect-not-contains html ">Reading<" "reading column")
       (expect-not-contains html ">Speaking<" "speaking column")
       (expect-not-contains html ">Writing<" "writing column")
       (expect-not-contains html "Reading: " "spelled-out skills")
       (expect-contains html "English" "language name")
       (expect-contains html "Native or bilingual" "English level")
       (expect-contains html "Professional working" "Dutch level")))
   (visual-themes)))

(define languages-suite
  (suite "language proficiency display"
         #:concurrent? #f
         (test "the reading, speaking and writing table is the default"
               (assert-no-error (lambda () (expect-table rich-persona))))
         (test "the list style prints one line per language"
               (assert-no-error (lambda () (expect-list list-persona))))
         (test "the list style reaches the ats theme and the text output"
               (assert-no-error
                (lambda ()
                  (let ((html (page list-persona 'ats))
                        (resume (render-plain-text #:locale 'en
                                                   #:persona list-persona)))
                    (expect-not-contains html "Reading: " "spelled-out skills")
                    (expect-contains html "Native or bilingual" "English level")
                    (expect-contains resume "English - Native or bilingual"
                                     "text language line")
                    (expect-contains resume "Dutch - Professional working"
                                     "text language line")))))
         (test "an unknown language style is refused"
               (assert-raises
                (lambda ()
                  (page (acons 'language-proficiency-style 'lists rich-persona)
                        'fatum))))
         (test "a language without any level prints no level"
               (assert-no-error
                (lambda ()
                  (let* ((languages '((en (name (en . "English")))))
                         (persona (acons 'language-proficiency-style
                                         'list
                                         (acons 'languages languages rich-persona)))
                         (html (page persona 'fatum)))
                    (expect-contains html "English" "language name")
                    (expect-not-contains html "English</strong> – "
                                         "level after a language without one")))))))

(define (spec)
  (dynamic-wind
    (lambda () #t)
    (lambda ()
      (veritas-run languages-suite))
    (lambda ()
      (catch #t
             (lambda () (delete-file-tree test-resources))
             (lambda args #t)))))
