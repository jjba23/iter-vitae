;; iter-vitae
;;
;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;; The persona DSL.  A persona is written as one `define-persona` form whose
;; fields read like the CV they describe, and the file is still ordinary Scheme:
;; a job is a `job` form, a language is a `language` form, and a translation is
;; a bare string (every locale) or a `locale` pair such as `(nl "Nederlands")`.
;; Underneath, the persona is a record and the entries are records; the renderer
;; reads the same settings alist it always has.

(define-module (veritas unit iter-vitae dsl)
  #:declarative? #t
  #:use-module (veritas veritas)
  #:use-module (srfi srfi-1)
  #:use-module (iter-vitae dsl)
  #:use-module (veritas support)
  #:export (spec))

;; A persona that uses every field, so the lowering is tested where it matters
;; rather than on the easy half.
(define-persona
 (name "Ada Lovelace")
 (title (en "Engineer") (nl "Ingenieur"))
 (title-link "example.org/job")
 (email "ada@example.org")
 (phone "+31 6 1234 5678")
 (links (blog "blog.example.org") (code "codeberg.org/ada"))
 (address (en "Main Street 1") (nl "Hoofdstraat 1"))
 (driver-licences (en "Category B"))
 (interests (en "Testing") (nl "Testen"))
 (summary (en "I write software.") (nl "Ik schrijf software."))
 (skills "Scala" "Kubernetes")
 (language 'en "English" 5)
 (language 'nl (translation (en "Dutch") (nl "Nederlands")) 4 3 4)
 (job (name "Acme")
      (location (en "Remote"))
      (position (en "Engineer"))
      (time (en "2020 => now"))
      (bullet (en "Built things") (nl "Bouwde dingen"))
      (bullet (en "Wrote tests")))
 (education (name "Test University")
            (location (en "Testville"))
            (position (en "BSc"))
            (time (en "2010 => 2014"))
            (bullet (en "Graduated with honors")))
 (picture "ada.png")
 (theme 'fatum)
 (zoom 0.9)
 (language-style 'list))

(define settings (persona->settings persona))

(define* (setting key #:optional default)
  (let ((found (assq-ref settings key)))
    (if found found default)))

(define dsl-suite
  (suite "persona DSL"
    #:concurrent? #f
    (test "a persona is a record the renderer can read"
      (assert-true (persona? persona)))
    (test "the contact details become one alist"
      (assert-equal #:expect '((emails . "ada@example.org")
                               (phone-numbers . "+31 6 1234 5678"))
        #:got (setting 'personal-contact)))
    (test "a bare string is a translation for every locale"
      (assert-equal #:expect '((all . "Ada Lovelace"))
        #:got (setting 'display-name)))
    (test "a locale pair is a translation for that locale"
      (assert-equal #:expect '((en . "Engineer") (nl . "Ingenieur"))
        #:got (setting 'job-title)))
    (test "one-line fields become a list of translations"
      (assert-equal #:expect '(((en . "Main Street 1")
                                (nl . "Hoofdstraat 1")))
        #:got (setting 'address-lines))
      (assert-equal #:expect '(((en . "Category B")))
        #:got (setting 'driver-licenses))
      (assert-equal #:expect '(((en . "Testing") (nl . "Testen")))
        #:got (setting 'interests-hobbies))
      (assert-equal #:expect '(((en . "I write software.")
                                (nl . "Ik schrijf software.")))
        #:got (setting 'short-intro)))
    (test "skills are one scanner-friendly translation each"
      (assert-equal #:expect '(((all . "Scala"))
                               ((all . "Kubernetes")))
        #:got (setting 'skills)))
    (test "links are an alist of the keys that were given"
      (assert-equal #:expect '((blog . "blog.example.org")
                               (code . "codeberg.org/ada"))
        #:got (setting 'personal-links)))
    (test "a job keeps its identity, its dates and one bullet per form"
      (assert-equal
        #:expect
        '((name (all . "Acme"))
          (location (en . "Remote"))
          (position (en . "Engineer"))
          (time (en . "2020 => now"))
          (experience ((en . "Built things") (nl . "Bouwde dingen"))
                      ((en . "Wrote tests"))))
        #:got (car (setting 'jobs))))
    (test "education entries have the same shape as jobs"
      (assert-equal
        #:expect
        '((name (all . "Test University"))
          (location (en . "Testville"))
          (position (en . "BSc"))
          (time (en . "2010 => 2014"))
          (experience ((en . "Graduated with honors"))))
        #:got (car (setting 'education))))
    (test "a language takes a name and a level"
      (assert-equal
        #:expect
        '((en (name (all . "English"))
              (proficiency (reading . 5)
                           (speaking . 5)
                           (writing . 5)))
          (nl (name (en . "Dutch") (nl . "Nederlands"))
              (proficiency (reading . 4)
                           (speaking . 3)
                           (writing . 4))))
        #:got (setting 'languages)))
    (test "a language with one level gives it to all three skills"
      (let ((settings
             (persona->settings
              (persona-from-fields
               (list (cons 'language (list 'ca "Català" 3)))))))
        (assert-equal #:expect '((ca (name (all . "Català"))
                                     (proficiency (reading . 3)
                                                  (speaking . 3)
                                                  (writing . 3))))
          #:got (assq-ref settings 'languages))))
    (test "a field with no form has no key, so a plain variable can serve"
      (assert-equal #:expect #f #:got (setting 'titles)))
    (test "the scalars reach the settings the renderer reads"
      (assert-equal #:expect 'fatum #:got (setting 'document-theme))
      (assert-equal #:expect 0.9 #:got (setting 'document-zoom))
      (assert-equal #:expect 'list
        #:got (setting 'language-proficiency-style))
      (assert-equal #:expect "ada.png"
        #:got (setting 'profile-picture)))
    (test "a field the persona left out is absent, so defaults apply"
      (assert-equal #:expect #f
        #:got (assq-ref (persona->settings
                         (persona-from-fields
                          (list (cons 'name
                                      (list "Ada")))))
                        'document-zoom)))
    (test "a computed list of fields splices into a job and a persona"
      (let* ((talks (map (lambda (title) (bullet (en title)))
                         '("Reproducible CVs" "Small tools")))
             (settings
              (persona->settings
               (persona-from-fields
                (list (job (name "Acme") (fields talks))
                      (fields (list (language 'en "English" 5))))))))
        (assert-equal #:expect '(((en . "Reproducible CVs"))
                                 ((en . "Small tools")))
          #:got (assq-ref (car (assq-ref settings 'jobs))
                          'experience))
        (assert-equal #:expect '(((name (all . "Acme"))
                                  (location)
                                  (position)
                                  (time)
                                  (experience ((en . "Reproducible CVs"))
                                              ((en . "Small tools")))))
          #:got (assq-ref settings 'jobs))
        (assert-equal #:expect '((en (name (all . "English"))
                                     (proficiency (reading . 5)
                                                  (speaking . 5)
                                                  (writing . 5))))
          #:got (assq-ref settings 'languages))))
    (test "a translated skill keeps its translation"
      (let ((settings
             (persona->settings
              (persona-from-fields
               (list (cons 'skills
                           (list "Scala"
                                 (translation (cons 'en "Python")
                                              (cons 'nl "Python")))))))))
        (assert-equal #:expect '(((all . "Scala"))
                                 ((en . "Python") (nl . "Python")))
          #:got (assq-ref settings 'skills))))
    (test "a heading form renames a section"
      (let ((settings
             (persona->settings
              (persona-from-fields
               (list (cons 'heading
                           (list 'education (cons 'en "Studies")))
                     (cons 'heading
                           (list 'language (cons 'nl "Talen"))))))))
        (assert-equal #:expect '((education (en . "Studies"))
                                 (language (nl . "Talen")))
          #:got (assq-ref settings 'titles))))
    (test "a proficiency form labels the scale"
      (let ((settings
             (persona->settings
              (persona-from-fields
               (list (cons 'proficiency
                           (list 'en
                                 "Basic"
                                 "Working"
                                 "Professional"
                                 "Fluent"
                                 "Native")))))))
        (assert-equal #:expect '((en (1 . "Basic")
                                     (2 . "Working")
                                     (3 . "Professional")
                                     (4 . "Fluent")
                                     (5 . "Native")))
          #:got (assq-ref settings 'language-proficiency))))
    (test "an unknown field is refused by name"
      (assert-raises
        (lambda ()
          (persona-from-fields (list (cons 'nickname (list "ada")))))))))

(define (spec)
  (dynamic-wind
    (lambda () #t)
    (lambda () (veritas-run dsl-suite))
    (lambda () (catch #t (lambda () #t) (lambda args #t)))))
