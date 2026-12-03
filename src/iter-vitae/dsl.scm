;; iter-vitae
;;
;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;;; Commentary:
;;;
;;; The persona DSL.  A persona file imports this module and calls
;;; `define-persona' once, which binds `persona' to a <persona> record:
;;;
;;;   (define-persona
;;;     (name "Ada Lovelace")
;;;     (title (en "Engineer") (nl "Ingenieur"))
;;;     (language (en "English" 5) (nl "Nederlands" 4 3 4))
;;;     (job (name "Acme")
;;;          (bullet (en "Built things") (nl "Bouwde dingen"))))
;;;
;;; A bare string is a translation for every locale, and a locale form is a
;;; translation for that locale.  The entries are records too, so a job, a
;;; degree and a language each have one shape rather than one alist per theme.
;;;
;;; The themes did not have to learn any of this: `persona->settings' lowers a
;;; record to the same alist a persona file used to define by hand, and the
;;; renderer fills whatever the file left out from `(iter-vitae defaults)'.  A
;;; file that predates the DSL keeps working untouched.

(define-module (iter-vitae dsl)
  #:declarative? #t
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-9)
  #:export (define-persona
            persona-form
            persona?
            persona->settings
            persona-from-fields
            name
            location
            position
            time
            bullet
            blog
            code
            linked-in
            job
            education
            language
            links
            fields
            translation
            locale
            en
            nl
            es
            de
            fr
            ca
            pt
            it))

;;; ====== Translations ======

;; A locale form collects into the pair the renderer has always read:
;; `(en "Engineer")` is `(en . "Engineer")`, and `(translation ...)` gathers the
;; pairs, a bare string standing for every locale.
(define-syntax locale
  (syntax-rules ()
    ((_ code text) (cons (quote code) text))))

(define-syntax en (syntax-rules () ((_ text) (locale en text))))
(define-syntax nl (syntax-rules () ((_ text) (locale nl text))))
(define-syntax es (syntax-rules () ((_ text) (locale es text))))
(define-syntax de (syntax-rules () ((_ text) (locale de text))))
(define-syntax fr (syntax-rules () ((_ text) (locale fr text))))
(define-syntax ca (syntax-rules () ((_ text) (locale ca text))))
(define-syntax pt (syntax-rules () ((_ text) (locale pt text))))
(define-syntax it (syntax-rules () ((_ text) (locale it text))))

(define (translation . values)
  "One text, in the locales VALUES gives it.

A string is the text for every locale; a pair is one locale's text; giving
both means the string wins where `all' is read first."
  (let loop ((remaining values) (every-locale #f) (per-locale '()))
    (cond
      ((null? remaining)
       (if every-locale
         (cons (cons 'all every-locale) (reverse per-locale))
         (reverse per-locale)))
      ((string? (car remaining))
       (loop (cdr remaining) (or every-locale (car remaining)) per-locale))
      ((and (pair? (car remaining)) (symbol? (car (car remaining))))
       (loop (cdr remaining) every-locale (cons (car remaining) per-locale)))
      (else
        (error "A translation is a string or a locale pair, not:"
               (car remaining))))))

;;; ====== Entries ======

;; A job and a degree print the same way: what it was, where, when, and what it
;; involved.  One record for both means the DSL cannot drift from the themes.
(define-record-type <entry>
  (%make-entry name location position time experience)
  entry?
  (name entry-name)
  (location entry-location)
  (position entry-position)
  (time entry-time)
  (experience entry-experience))

;;; ====== Languages ======

(define-record-type <language>
  (%make-language code name proficiency)
  language?
  (code language-code)
  (name language-name)
  (proficiency language-levels))

;;; ====== The persona ======

(define-record-type <persona>
  (%make-persona display-name job-title job-title-link emails phone-numbers
                 personal-links address-lines driver-licenses
                 interests-hobbies short-intro skills languages titles jobs
                 education language-proficiency profile-picture document-theme
                 document-zoom language-proficiency-style)
  persona?
  (display-name persona-display-name set-persona-display-name!)
  (job-title persona-job-title set-persona-job-title!)
  (job-title-link persona-job-title-link set-persona-job-title-link!)
  (emails persona-emails set-persona-emails!)
  (phone-numbers persona-phone-numbers set-persona-phone-numbers!)
  (personal-links persona-personal-links set-persona-personal-links!)
  (address-lines persona-address-lines set-persona-address-lines!)
  (driver-licenses persona-driver-licenses set-persona-driver-licenses!)
  (interests-hobbies persona-interests-hobbies set-persona-interests-hobbies!)
  (short-intro persona-short-intro set-persona-short-intro!)
  (skills persona-skills set-persona-skills!)
  (languages persona-languages set-persona-languages!)
  (titles persona-titles set-persona-titles!)
  (jobs persona-jobs set-persona-jobs!)
  (education persona-education set-persona-education!)
  (language-proficiency persona-language-proficiency
                        set-persona-language-proficiency!)
  (profile-picture persona-profile-picture set-persona-profile-picture!)
  (document-theme persona-document-theme set-persona-document-theme!)
  (document-zoom persona-document-zoom set-persona-document-zoom!)
  (language-proficiency-style persona-language-proficiency-style
                              set-persona-language-proficiency-style!))

;;; ====== The forms a persona is written with ======

;; The persona is one form: every field is `(field value ...)`, and a field
;; that can repeat (a job, a line of the address, a bullet) repeats by being
;; written again.  The values are ordinary Scheme: a string, a locale pair, or
;; a call to one of the constructors below.
(define-syntax persona-form
  (syntax-rules ()
    ((_ (field value ...) ...)
     (persona-from-fields (list (cons 'field (list value ...)) ...)))))

;; `define-persona' binds the name `persona', and a `define' introduced by a
;; template binds in this module rather than in the persona file, so the name
;; and the value are given the caller's scope before the definition is made.
(define-syntax define-persona
  (lambda (stx)
    (syntax-case stx ()
      ((_ form ...)
       (with-syntax ((target (datum->syntax stx 'persona))
                     (value (datum->syntax stx
                                           #'(persona-form form ...))))
         #'(define target value))))))

;; The fields inside a job, a degree and a link list.  A field is the pair the
;; parser reads, so `(job (name "Acme"))` is a job whose name field is
;; `(name . ("Acme"))`.
(define (name . values)
  (cons 'name values))

(define (location . values)
  (cons 'location values))

(define (position . values)
  (cons 'position values))

(define (time . values)
  (cons 'time values))

(define (bullet . values)
  (cons 'bullet values))

(define (blog . values)
  (cons 'blog values))

(define (code . values)
  (cons 'code values))

(define (linked-in . values)
  (cons 'linked-in values))

;; A job and a degree take the same fields; `bullet' is one line of what it
;; involved, and repeating it makes the list.  In the persona form the head is
;; read as the field name, and outside it — inside a `(fields ...)' splice — the
;; same name builds the same pair, so a helper can contribute a whole job.
(define (job . fields)
  (cons 'job fields))

(define (education . fields)
  (cons 'education fields))

(define (language code language-name . level-values)
  (cons 'language
        (cons code
              (cons language-name level-values))))

(define (links . fields)
  (cons 'links fields))

;; A computed list of fields joining the ones written out: `(fields (talks ...))`
;; inside a job, or `(fields (map ...))` at the persona level.
(define (fields values)
  (cons 'fields (list values)))

;;; ====== Reading a form at run time ======

(define (levels . values)
  "The reading, speaking and writing levels a language form gave."
  (case (length values)
    ((0) '())
    ((1) (let ((level (car values)))
           `((reading . ,level)
             (speaking . ,level)
             (writing . ,level))))
    ((3) `((reading . ,(first values))
           (speaking . ,(second values))
           (writing . ,(third values))))
    (else
      (error "A language takes one level, or reading, speaking and writing:"
             values))))

(define (number-labels labels)
  "A proficiency form's labels, numbered from one."
  (map (lambda (label level) (cons level label))
       labels
       (iota (length labels) 1)))

(define (make-language-record code language-name . level-values)
  "One language: its code, its name, and one level or three.

The name is a string for every locale, or a `(translation ...)` when the CV is
multilingual; the levels are reading, speaking and writing in that order."
  (%make-language code
                  (if (string? language-name)
                    `((all . ,language-name))
                    language-name)
                  (apply levels level-values)))

(define (make-link-list fields)
  "The personal links a theme may show, as the alist the renderer expects."
  (map (lambda (field) (cons (car field) (first (cdr field)))) fields))

(define (field-groups fields key)
  "The values of every occurrence of KEY, one list per occurrence."
  (filter-map (lambda (field) (and (eq? (car field) key) (cdr field)))
              fields))

(define (splice-fields fields)
  "Flatten `(fields ...)' splices into the fields around them.

A repeated field is written as a form, so a helper cannot add one to a job or a
persona by being called there; `(fields (talks ...))' is how a computed list of
fields joins the ones written out."
  (append-map (lambda (field)
                (if (eq? (car field) 'fields)
                  (first (cdr field))
                  (list field)))
              fields))

(define (field-translation fields key)
  "One translation built from everything given for KEY."
  (apply translation
         (append-map (lambda (group) group) (field-groups fields key))))

(define (entry-from-fields fields)
  "Build the job or degree that FIELDS describes."
  (let ((spliced (splice-fields fields)))
    (%make-entry (field-translation spliced 'name)
                 (field-translation spliced 'location)
                 (field-translation spliced 'position)
                 (field-translation spliced 'time)
                 (map (lambda (group) (apply translation group))
                      (field-groups spliced 'bullet)))))

;;; ====== Lowering: the alist the renderer reads ======

(define (entry->alist entry)
  (list (cons 'name (entry-name entry))
        (cons 'location (entry-location entry))
        (cons 'position (entry-position entry))
        (cons 'time (entry-time entry))
        (cons 'experience (entry-experience entry))))

(define (language->alist language)
  (cons (language-code language)
        (list (cons 'name (language-name language))
              (cons 'proficiency (language-levels language)))))

(define (given value)
  "Whether VALUE was written, rather than merely defaulted."
  (not (or (not value) (and (list? value) (null? value)))))

(define (contact-of persona)
  "The contact alist, with only the details the persona gave."
  (filter-map (lambda (pair) (and (cdr pair) pair))
              (list (cons 'emails (persona-emails persona))
                    (cons 'phone-numbers (persona-phone-numbers persona)))))

(define (persona->settings persona)
  "Lower PERSONA to the settings alist the renderer and the themes read.

A field the persona never wrote is absent, so the renderer's defaults apply
exactly as they do to a persona file that defined nothing."
  (filter-map
   (lambda (field)
     (and (given (cdr field)) field))
   (list (cons 'display-name (persona-display-name persona))
         (cons 'job-title (persona-job-title persona))
         (cons 'job-title-link (persona-job-title-link persona))
         (cons 'personal-contact (contact-of persona))
         (cons 'personal-links (persona-personal-links persona))
         (cons 'address-lines (persona-address-lines persona))
         (cons 'driver-licenses (persona-driver-licenses persona))
         (cons 'interests-hobbies (persona-interests-hobbies persona))
         (cons 'short-intro (persona-short-intro persona))
         (cons 'skills (persona-skills persona))
         (cons 'languages (map language->alist (persona-languages persona)))
         (cons 'titles (persona-titles persona))
         (cons 'jobs (map entry->alist (persona-jobs persona)))
         (cons 'education (map entry->alist (persona-education persona)))
         (cons 'language-proficiency (persona-language-proficiency persona))
         (cons 'profile-picture (persona-profile-picture persona))
         (cons 'document-theme (persona-document-theme persona))
         (cons 'document-zoom (persona-document-zoom persona))
         (cons 'language-proficiency-style
               (persona-language-proficiency-style persona)))))

;;; ====== Building the record from the forms ======

(define (add-line! current lines)
  (append current lines))

(define (persona-field! persona field)
  "Apply one (NAME . VALUES) field to PERSONA, and return it."
  (let ((name (car field))
        (values (cdr field)))
    (case name
      ((name)
       (set-persona-display-name! persona (apply translation values)))
      ((title)
       (set-persona-job-title! persona (apply translation values)))
      ((title-link)
       (set-persona-job-title-link! persona (apply translation values)))
      ((email)
       (set-persona-emails! persona (first values)))
      ((phone)
       (set-persona-phone-numbers! persona (first values)))
      ((links)
       (set-persona-personal-links! persona (make-link-list values)))
      ((address)
       (set-persona-address-lines!
        persona
        (add-line! (persona-address-lines persona)
                   (list (apply translation values)))))
      ((driver-licences)
       (set-persona-driver-licenses!
        persona
        (add-line! (persona-driver-licenses persona)
                   (list (apply translation values)))))
      ((interests)
       (set-persona-interests-hobbies!
        persona
        (add-line! (persona-interests-hobbies persona)
                   (list (apply translation values)))))
      ((summary)
       (set-persona-short-intro!
        persona
        (add-line! (persona-short-intro persona)
                   (list (apply translation values)))))
      ((skills)
       (set-persona-skills!
        persona
        (add-line! (persona-skills persona)
                   (map (lambda (skill)
                          (if (string? skill)
                            `((all . ,skill))
                            skill))
                        values))))
      ((language)
       (set-persona-languages!
        persona
        (add-line! (persona-languages persona)
                   (list (apply make-language-record values)))))
      ((job)
       (set-persona-jobs!
        persona
        (add-line! (persona-jobs persona) (list (entry-from-fields values)))))
      ((education)
       (set-persona-education!
        persona
        (add-line! (persona-education persona)
                   (list (entry-from-fields values)))))
      ((headings)
       (set-persona-titles! persona values))
      ((heading)
       (set-persona-titles!
        persona
        (append (persona-titles persona)
                (list (cons (first values)
                            (apply translation (cdr values)))))))
      ((proficiency)
       (set-persona-language-proficiency!
        persona
        (append (persona-language-proficiency persona)
                (list (cons (first values)
                            (number-labels (cdr values)))))))
      ((picture)
       (set-persona-profile-picture! persona (first values)))
      ((theme)
       (set-persona-document-theme! persona (first values)))
      ((zoom)
       (set-persona-document-zoom! persona (first values)))
      ((language-style)
       (set-persona-language-proficiency-style! persona (first values)))
      (else
        (error "Unknown persona field; see the field reference:" name))))
  persona)

(define (persona-from-fields fields)
  "Build a <persona> from the (NAME . VALUES) pairs of a define-persona form."
  (let loop ((remaining (splice-fields fields))
             (persona (%make-persona #f #f #f #f #f #f '() '() '() '() '() '() '()
                                     '() '() '() #f #f #f #f)))
    (if (null? remaining)
      persona
      (loop (cdr remaining) (persona-field! persona (car remaining))))))
