;; iter-vitae
;;
;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;; An interactive wizard for the one file Iter Vitae cannot generate for you:
;; the persona.  It asks the questions a CV answers, then writes ordinary Scheme
;; data that the renderer already understands.  Everything is optional except
;; the name and the job title, and every answer can be skipped by pressing
;; Enter, so a first persona takes a minute instead of reading the field
;; reference first.

(define-module (iter-vitae wizard)
  #:declarative? #t
  #:use-module (ice-9 format)
  #:use-module (ice-9 rdelim)
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-13)
  #:use-module (iter-vitae defaults)
  #:use-module (iter-vitae prelude)
  #:export (run-wizard persona-source parse-locales level-from-answer))

;; ---------------------------------------------------------------------------
;; Terminal styling
;;
;; Colour and emoji make the questions easier to scan, but they must never end
;; up in a redirected transcript or break a test.  Styling is therefore only
;; used when stdout is a terminal, NO_COLOR is unset and TERM is not dumb.
;; ---------------------------------------------------------------------------

(define (styling?)
  (and (not (getenv "NO_COLOR"))
    (not (equal? (getenv "TERM") "dumb"))
    (isatty? (current-output-port))))

(define (paint code text)
  (if (styling?)
    (string-append "\033[" code "m" text "\033[0m")
    text))

(define (bold text) (paint "1" text))
(define (cyan text) (paint "36" text))
(define (green text) (paint "32" text))
(define (yellow text) (paint "33" text))
(define (grey text) (paint "90" text))

(define (section icon title)
  (newline)
  (format #t "~a ~a\n" (cyan "━━") (bold (format #f "~a ~a" icon title))))

(define (hint text)
  (format #t "   ~a\n" (grey text)))

;; ---------------------------------------------------------------------------
;; Asking questions
;; ---------------------------------------------------------------------------

;; Print @var{label} and read one answer.  An empty answer selects
;; @var{default}; a required question asks again instead of returning empty.
(define* (ask label #:key default (required? #f) help note)
  (when help (hint help))
  (let loop ()
    (display (cyan "? "))
    (display (bold label))
    (when (and default (not (string-null? default)))
      (format #t " ~a" (grey (format #f "[~a]" default))))
    (when note (format #t " ~a" (grey note)))
    (display ": ")
    (force-output)
    (let ((line (read-line (current-input-port))))
      (when (eof-object? line)
        (throw 'wizard-cancelled 'eof))
      (let ((trimmed (string-trim-both line)))
        (cond
          ((string-null? trimmed)
           (cond
             ((and default (not (string-null? default))) default)
             (required?
               (format #t "  ~a\n"
                       (yellow "⚠ This one is required — please type an answer."))
               (loop))
             (else "")))
          (else trimmed))))))

(define* (ask-yes-no question #:key (default #f))
  (let loop ()
    (let ((answer (string-downcase
                   (ask question #:default (if default "Y" "n")))))
      (cond
        ((member answer '("y" "yes")) #t)
        ((member answer '("n" "no")) #f)
        (else
          (hint "Please type y (yes) or n (no).")
          (loop))))))

;; Collect one item per line until the user enters an empty line.  Used for
;; bullet points, summary paragraphs and free-form lists.
(define* (ask-lines label #:key help)
  (when help (hint help))
  (hint "One per line. Press Enter on an empty line when you are done.")
  (let loop ((number 1) (items '()))
    (let ((line (ask (format #f "  ~a" number)
                     #:note "(Enter to finish)")))
      (if (string-null? line)
        (reverse items)
        (loop (+ number 1) (cons line items))))))

(define (split-commas value)
  (if (string-null? value)
    '()
    (remove string-null?
            (map string-trim-both
                 (string-split
                  (string-map (lambda (c)
                                (if (char=? c #\;) #\, c))
                              value)
                  #\,)))))

;; ---------------------------------------------------------------------------
;; Languages and translated answers
;; ---------------------------------------------------------------------------

(define (locale-code? code)
  (and (not (string-null? code))
    (not (string=? code "all"))
    (char-alphabetic? (string-ref code 0))
    (every (lambda (char)
             (or (char-alphabetic? char)
               (char-numeric? char)
               (char=? char #\-)))
           (string->list code))))

;; Turn "en, nl, es" into ("en" "nl" "es"), or #f for an empty or invalid
;; choice.  The first language is the one used for the questions.
(define (parse-locales value)
  (and (string? value)
    (let* ((codes (map string-downcase (split-commas value)))
           (unique (delete-duplicates codes string=?)))
      (and (not (null? unique))
        (every locale-code? unique)
        unique))))

(define (locale-name locale)
  (case locale
    ((en) "English")
    ((nl) "Dutch")
    ((es) "Spanish")
    ((fr) "French")
    ((de) "German")
    ((pt) "Portuguese")
    ((it) "Italian")
    ((ca) "Catalan")
    (else (string-upcase (locale-code locale)))))

(define (locales-label locales)
  (string-join (map locale-name locales) ", "))

(define* (ask-locales #:key (default 'en))
  (section "🌐" "CV languages")
  (hint "Type language codes separated by commas, e.g. en,nl,es.")
  (hint "The first language is used for the questions; the others are translations.")
  (let loop ()
    (let* ((answer (ask "Languages" #:default (locale-code default)))
           (codes (parse-locales answer)))
      (if codes
        (let ((locales (map string->symbol codes)))
          (format #t "   ~a ~a\n"
                  (grey "Selected:") (bold (locales-label locales)))
          locales)
        (begin
          (hint "⚠ Use codes such as en, nl or pt-BR, separated by commas.")
          (loop))))))

;; Ask the same question once per locale.  The first answer is the source text;
;; for the others, pressing Enter reuses it.  The result is an alist such as
;; ((en . "Ada") (nl . "Ada")), ready to be written as a translation-alist.
(define* (ask-translated label #:key (locales '(en)) (required? #f) help)
  (when help (hint help))
  (let* ((primary (car locales))
         (source (ask label #:required? required?)))
    (cons (cons primary source)
          (map (lambda (locale)
                 (cons locale
                       (ask (format #f "~a in ~a"
                                    label (locale-name locale))
                            #:default source
                            #:required? required?)))
               (cdr locales)))))

;; Combine the per-locale lists into one list of translation-alists.  Every
;; locale has the same number of items because the translations follow the
;; source list one line at a time.
(define (transpose-items locales per-locale)
  (let ((items (assq-ref per-locale (car locales))))
    (map (lambda (index)
           (map (lambda (locale)
                  (cons locale
                        (list-ref (assq-ref per-locale locale) index)))
                locales))
         (iota (length items)))))

;; Ask a list of lines in the first language, then the corresponding translated
;; line in every other language.  Empty answers reuse the source line.
(define* (ask-translated-lines label #:key (locales '(en)) help)
  (when help (hint help))
  (let* ((primary (car locales))
         (items (ask-lines label)))
    (if (null? items)
      '()
      (transpose-items
       locales
       (cons (cons primary items)
             (map (lambda (locale)
                    (cons locale
                          (map (lambda (item number)
                                 (ask (format #f "  ~a in ~a"
                                              number (locale-name locale))
                                      #:default item))
                               items (iota (length items) 1))))
                  (cdr locales)))))))

;; Skills are entered as one comma-separated answer in the first language, then
;; translated skill by skill.
(define* (ask-translated-skills label #:key (locales '(en)) help)
  (when help (hint help))
  (let* ((primary (car locales))
         (items (split-commas (ask label))))
    (if (null? items)
      '()
      (transpose-items
       locales
       (cons (cons primary items)
             (map (lambda (locale)
                    (cons locale
                          (map (lambda (item number)
                                 (ask (format #f "  ~a in ~a"
                                              number (locale-name locale))
                                      #:default item))
                               items (iota (length items) 1))))
                  (cdr locales)))))))

(define (ask-theme)
  (section "🎨" "Choose a look")
  (format #t "  ~a  ~a  ~a\n"
          (cyan "1") (bold "ef-cyprus") (grey "light green, modern (recommended)"))
  (format #t "  ~a  ~a  ~a\n"
          (cyan "2") (bold "fundamental") (grey "black and white, simplest, offline-safe"))
  (format #t "  ~a  ~a  ~a\n"
          (cyan "3") (bold "fatum") (grey "bold and technical, for engineers"))
  (format #t "  ~a  ~a  ~a\n"
          (cyan "4") (bold "lapis") (grey "fatum in greys and blues, serif and mono faces"))
  (format #t "  ~a  ~a  ~a\n"
          (cyan "5") (bold "ats") (grey "plain text, for online application systems"))
  (hint "Not sure? Press Enter for ef-cyprus.")
  (let loop ()
    (let ((answer (string-downcase (ask "Theme" #:default "1"))))
      (cond
        ((member answer '("1" "ef-cyprus")) 'ef-cyprus)
        ((member answer '("2" "fundamental")) 'fundamental)
        ((member answer '("3" "fatum")) 'fatum)
        ((member answer '("4" "lapis")) 'lapis)
        ((member answer '("5" "ats")) 'ats)
        (else
          (hint "⚠ Please choose 1, 2, 3, 4 or 5.")
          (loop))))))

;; The standard five-level CV scale, with a few friendly aliases.  Names are
;; easier to remember than bare numbers, so both are accepted.
(define proficiency-choices
  '((1 "Elementary" ("elementary" "basic"))
    (2 "Limited working" ("limited" "limited working"))
    (3 "Professional working" ("professional" "professional working"))
    (4 "Full professional" ("full" "full professional"))
    (5 "Native or bilingual" ("native" "bilingual" "native or bilingual"))))

(define (show-proficiency-menu)
  (hint "Use the standard CV scale (a number or a name works):")
  (for-each (lambda (choice)
              (format #t "   ~a  ~a\n"
                      (cyan (number->string (car choice)))
                      (cadr choice)))
            proficiency-choices))

(define (level-from-answer answer)
  (let* ((value (string-downcase (string-trim-both answer)))
         (number (string->number value)))
    (or (and (exact-integer? number) (<= 1 number 5) number)
      (let ((choice
             (find (lambda (entry)
                     (or (string=? value (cadr entry))
                       (member value (caddr entry))))
                   proficiency-choices)))
        (and choice (car choice))))))

(define (ask-level label default)
  (let loop ()
    (let* ((answer (ask label #:default (number->string default)))
           (level (level-from-answer answer)))
      (if level
        level
        (begin
          (hint "⚠ Choose 1–5, or a name such as \"native\" or \"full\".")
          (loop))))))

;; ---------------------------------------------------------------------------
;; Collecting one persona
;; ---------------------------------------------------------------------------

(define* (ask-job #:key (locales '(en)))
  `((name . ,(ask-translated "Company" #:locales locales #:required? #t
                             #:help "The employer or organisation."))
    (position . ,(ask-translated "Job title" #:locales locales #:required? #t
                                 #:help "Your role there, e.g. Back-end Developer."))
    (time . ,(ask-translated "Period" #:locales locales
                             #:help "For example: 2022 => present"))
    (location . ,(ask-translated "Location" #:locales locales
                                 #:help "For example: Amsterdam, Netherlands"))
    (experience . ,(ask-translated-lines
                    "Achievement" #:locales locales
                    #:help "Start each line with a verb, e.g. \"Built ...\"."))))

(define* (ask-education #:key (locales '(en)))
  `((name . ,(ask-translated "Institution" #:locales locales #:required? #t
                             #:help "School, university or course provider."))
    (position . ,(ask-translated "Degree or course" #:locales locales
                                 #:required? #t))
    (time . ,(ask-translated "Period" #:locales locales
                             #:help "For example: 2016 => 2020"))
    (location . ,(ask-translated "Location" #:locales locales))
    (experience . ,(ask-translated-lines
                    "Highlight" #:locales locales
                    #:help "An achievement, or \"Coursework: ...\" for relevant modules."))))

(define (ask-language-code)
  (let loop ()
    (let ((code (string-downcase
                 (ask "Language code" #:required? #t
                      #:help "A short tag such as en, nl or es."))))
      (if (locale-code? code)
        code
        (begin
          (hint "⚠ Use letters, numbers or hyphens, e.g. en, nl or pt-BR.")
          (loop))))))

(define* (ask-language #:key (locales '(en)))
  (let ((code (ask-language-code))
        (name (ask-translated "Language name" #:locales locales #:required? #t
                              #:help "For example: English, Dutch, Spanish.")))
    (show-proficiency-menu)
    (hint "Rate reading, speaking and writing; press Enter for a working level.")
    (hint "Names such as \"native\" or \"full\" are accepted too.")
    (cons code
          (list (cons 'name name)
                (cons 'proficiency
                      `((reading . ,(ask-level "  Reading level" 3))
                        (speaking . ,(ask-level "  Speaking level" 3))
                        (writing . ,(ask-level "  Writing level" 3))))))))

(define (ask-loop first-question next-question entry-label ask-one)
  (let loop ((entries '()) (number 1))
    (if (ask-yes-no (if (null? entries) first-question next-question)
                    #:default (null? entries))
      (begin
        (format #t "\n~a\n"
                (bold (format #f "  ~a ~a" entry-label number)))
        (loop (cons (ask-one) entries) (+ number 1)))
      (reverse entries))))

;; Section headings are an advanced, optional feature: the defaults are good,
;; but a wizard that claims to cover the persona should not hide them.  Only
;; the headings the user renames are stored; the rest keep their translations.
(define heading-keys
  '(short-intro work-experience education skills language reading speaking
                writing interests-hobbies driver-license my-links professional-summary
                additional-information))

(define* (heading-label key #:optional (locale 'en) (fallback 'en))
  (let ((label (assq-ref-all-or-lang (assq-ref titles key) locale)))
    (if (string-null? label)
      (let ((fallback-label (assq-ref-all-or-lang (assq-ref titles key)
                                                  fallback)))
        (if (string-null? fallback-label)
          (symbol->string key)
          fallback-label))
      label)))

(define* (ask-heading-overrides-for-locale #:key (locale 'en) (primary 'en))
  (format #t "\n~a\n"
          (bold (format #f "  Headings in ~a" (locale-name locale))))
  (hint "Enter a number to rename a heading, or press Enter to finish.")
  (for-each
   (lambda (key number)
     (format #t "  ~a  ~a\n" (cyan (number->string number))
             (heading-label key locale primary)))
   heading-keys
   (iota (length heading-keys) 1))
  (let loop ((overrides '()))
    (let ((answer (ask "Number to rename")))
      (if (string-null? answer)
        (reverse overrides)
        (let ((number (string->number answer)))
          (if (and (exact-integer? number)
                (<= 1 number (length heading-keys)))
            (let* ((key (list-ref heading-keys (- number 1)))
                   (label (heading-label key locale primary))
                   (new-heading
                    (ask (format #f "New text for ~a" label)
                         #:required? #t)))
              (format #t "  ~a Renamed ~a to \"~a\".\n"
                      (green "✔") label new-heading)
              (loop (acons key new-heading overrides)))
            (begin
              (hint "⚠ Please type a number from the list, or press Enter to finish.")
              (loop overrides))))))))

(define* (ask-heading-overrides #:key (locales '(en)))
  (if (ask-yes-no "Customize section headings?" #:default #f)
    (let ((overrides
           (map (lambda (locale)
                  (cons locale
                        (ask-heading-overrides-for-locale
                         #:locale locale #:primary (car locales))))
                locales)))
      (filter (lambda (entry) (pair? (cdr entry))) overrides))
    '()))

;; Build a full `titles' alist from the defaults, replacing the headings that
;; were renamed in each locale.  Other translations survive untouched.
(define (titles-with-overrides overrides)
  (map (lambda (entry)
         (let* ((key (car entry))
                (translations (cdr entry))
                (updated
                 (fold (lambda (locale-overrides translations)
                         (let ((replacement (assq-ref (cdr locale-overrides)
                                                      key)))
                           (if replacement
                             (cons (cons (car locale-overrides) replacement)
                                   (remove (lambda (pair)
                                             (eq? (car pair)
                                                  (car locale-overrides)))
                                           translations))
                             translations)))
                       translations
                       overrides)))
           (cons key updated)))
       titles))

(define* (collect-persona #:key (locales '(en)))
  (section "👤" "About you")
  (hint "Only your name and job title are required.")
  (when (> (length locales) 1)
    (hint "Press Enter on a translation to reuse the first language."))
  (let* ((display-name (ask-translated "Full name" #:locales locales
                                       #:required? #t
                                       #:help "The name at the top of your CV."))
         (job-title (ask-translated "Job title" #:locales locales
                                    #:required? #t
                                    #:help "For example: Software Engineer, Teacher, Product Manager."))
         (job-title-link (ask-translated
                          "Link for your job title (optional)" #:locales locales
                          #:help "Paste a profile page; https:// is added automatically."))
         (theme (ask-theme))

         (emails (begin
                   (section "📫" "Contact")
                   (ask "E-mail (optional)"
                        #:help "Shown as a clickable e-mail link.")))
         (phone-numbers (ask "Phone number (optional)"
                             #:help "Shown as a clickable phone link."))

         (blog (begin
                 (section "🔗" "On the internet")
                 (ask "Blog or website (optional)"
                      #:help "Example: example.org")))
         (code (ask "Code hosting profile (optional)"
                    #:help "Example: codeberg.org/yourname"))
         (linked-in (ask "LinkedIn profile (optional)"
                         #:help "Example: linkedin.com/in/yourname"))

         (address-lines (begin
                          (section "🌍" "Location")
                          (ask-translated-lines
                           "Address line" #:locales locales
                           #:help "City and country is enough; a street address is not required.")))
         (short-intro (begin
                        (section "📝" "Summary")
                        (ask-translated-lines
                         "Paragraph" #:locales locales
                         #:help "Two or three sentences about what you do and want next.")))
         (skills (begin
                   (section "🛠" "Skills")
                   (ask-translated-skills
                    "Skills, separated by commas (optional)" #:locales locales
                    #:help "Example: Python, SQL, project management.")))
         (jobs (begin
                 (section "💼" "Work experience")
                 (hint "Newest first. Press Enter to add a job, or type n to skip.")
                 (ask-loop "Add a job?" "Add another job?" "Job"
                           (lambda () (ask-job #:locales locales)))))
         (education (begin
                      (section "🎓" "Education")
                      (hint "Most recent first. Press Enter to add one, or type n to skip.")
                      (ask-loop "Add an education entry?"
                                "Add another education entry?"
                                "Education"
                                (lambda () (ask-education #:locales locales)))))
         (languages (begin
                      (section "🗣" "Languages")
                      (hint "Press Enter to add a language, or type n to skip.")
                      (ask-loop "Add a language?" "Add another language?"
                                "Language"
                                (lambda () (ask-language #:locales locales)))))
         (interests-hobbies (begin
                              (section "🎸" "Interests and hobbies")
                              (ask-translated-lines "Interest" #:locales locales)))
         (driver-licenses (begin
                            (section "🚗" "Driving")
                            (ask-translated-lines
                             "Driver licence" #:locales locales
                             #:help "Example: B driver's licence.")))
         (titles (begin
                   (section "🧩" "Advanced (optional)")
                   (hint "Most people can leave these as they are.")
                   (let ((overrides (ask-heading-overrides #:locales locales)))
                     (if (null? overrides)
                       '()
                       (titles-with-overrides overrides))))))

    `((display-name . ,display-name)
      (job-title . ,job-title)
      (job-title-link . ,job-title-link)
      (personal-contact . ((emails . ,emails)
                           (phone-numbers . ,phone-numbers)))
      (personal-links . ((blog . ,blog)
                         (code . ,code)
                         (linked-in . ,linked-in)))
      (address-lines . ,address-lines)
      (driver-licenses . ,driver-licenses)
      (interests-hobbies . ,interests-hobbies)
      (languages . ,languages)
      (education . ,education)
      (titles . ,titles)
      (skills . ,skills)
      (short-intro . ,short-intro)
      (jobs . ,jobs)
      (document-theme . ,theme))))

;; ---------------------------------------------------------------------------
;; Writing the persona file
;; ---------------------------------------------------------------------------

(define (persona-ref persona key)
  (let ((entry (assq key persona)))
    (and entry (cdr entry))))

;; A value written as DSL text.  Strings go through `~s', so a quote or a
;; backslash in an answer survives the round trip.
(define (dsl-string value)
  (format #f "~s" value))

;; One translation as DSL text: a bare string when it says the same thing in
;; every locale, otherwise a locale form per language.  The DSL's `translation'
;; reads `all' first, so a string is the honest spelling of a fallback.
(define (dsl-translation translation)
  (cond
    ((string? translation) (dsl-string translation))
    ((or (not translation) (null? translation)) #f)
    (else
      (let ((all (assq-ref translation 'all)))
        (if all
          (dsl-string all)
          (string-join
           (map (lambda (pair)
                  (format #f "(~a ~s)" (car pair) (cdr pair)))
                translation)
           " "))))))

;; A value as one DSL expression: a string when it says the same thing
;; everywhere, and a `(translation ...)' when it is per-locale.  The name of a
;; language and a translated skill take one expression, not a value list.
(define (dsl-value translation)
  (cond
    ((string? translation) (dsl-string translation))
    ((or (not translation) (null? translation)) #f)
    (else
      (let* ((all (assq-ref translation 'all))
             (text (dsl-translation translation)))
        (if all
          (dsl-string all)
          (and text (format #f "(translation ~a)" text)))))))

(define (dsl-name translation)
  (dsl-value translation))

(define (dsl-field name translation)
  (let ((text (dsl-translation translation)))
    (and text (format #f "  (~a ~a)" name text))))

(define (dsl-fields name translations)
  (filter-map (lambda (translation) (dsl-field name translation))
              (or translations '())))

;; A line of a `job' or an `education' form, nested one level in.
(define (dsl-sub-field name translation)
  (let ((text (dsl-translation translation)))
    (and text (format #f "(~a ~a)" name text))))

(define (dsl-entry form entry)
  (let* ((name (symbol->string form))
         (indent (make-string (+ 4 (string-length name)) #\space))
         (fields
          (filter-map identity
                      (list (dsl-sub-field 'name (assq-ref entry 'name))
                            (dsl-sub-field 'location
                                           (assq-ref entry 'location))
                            (dsl-sub-field 'position
                                           (assq-ref entry 'position))
                            (dsl-sub-field 'time (assq-ref entry 'time)))))
         (bullets (filter-map
                   (lambda (bullet) (dsl-sub-field 'bullet bullet))
                   (or (assq-ref entry 'experience) '())))
         (all (append fields bullets)))
    (and (pair? all)
      (format #f "  (~a ~a)" name (string-join all (string-append "\n" indent))))))

(define (dsl-entries form entries)
  (filter-map (lambda (entry) (dsl-entry form entry)) (or entries '())))

(define (dsl-skills skills)
  (let ((texts (filter-map dsl-value (or skills '()))))
    (if (null? texts)
      '()
      (list (format #f "  (skills ~a)" (string-join texts " "))))))

;; One `(language ...)' per language.  The name is a bare string when it is the
;; same everywhere, and the three levels collapse to one when they agree.
(define (dsl-language language)
  (let* ((code (car language))
         (profile (cdr language))
         (proficiency (assq-ref profile 'proficiency))
         (levels (list (assq-ref proficiency 'reading)
                       (assq-ref proficiency 'speaking)
                       (assq-ref proficiency 'writing))))
    (format #f "  (language '~a ~a ~a)"
            code
            (dsl-name (assq-ref profile 'name))
            (string-join (map number->string
                              (if (apply = levels) (list (car levels)) levels))
                         " "))))

(define (dsl-languages languages)
  (map dsl-language (or languages '())))

;; A renamed heading, one form per key, the key quoted like every other
;; symbol the DSL takes.
(define (dsl-heading entry)
  (let ((key (car entry))
        (translation (cdr entry)))
    (let ((text (dsl-translation translation)))
      (and text (format #f "  (heading '~a ~a)" key text)))))

(define (dsl-headings titles)
  (filter-map dsl-heading (or titles '())))

;; The labels of the five-level scale, for the locales the CV is written in.
;; The defaults cover English, Dutch and Spanish; a CV in another language
;; simply has no scale to write down.
(define (dsl-proficiency locale)
  (let ((scale (assq-ref language-proficiency locale)))
    (and (list? scale)
      (format #f "  (proficiency '~a ~a)"
              locale
              (string-join (map (lambda (level)
                                  (dsl-string (assq-ref scale level)))
                                '(1 2 3 4 5))
                           " ")))))

(define (persona-fields persona locales)
  "The `(field ...)' lines a persona file is written with."
  (let* ((contact (or (persona-ref persona 'personal-contact) '()))
         (links (or (persona-ref persona 'personal-links) '()))
         (email (assq-ref contact 'emails))
         (phone (assq-ref contact 'phone-numbers))
         (link-fields
          (filter-map (lambda (key)
                        (let ((value (assq-ref links key)))
                          (and value
                            (not (string-null? value))
                            (format #f "(~a ~s)" key value))))
                      '(blog code linked-in))))
    (append
     (filter-map
      identity
      (list (dsl-field 'name (persona-ref persona 'display-name))
            (dsl-field 'title (persona-ref persona 'job-title))
            (dsl-field 'title-link (persona-ref persona 'job-title-link))
            (and email
              (not (string-null? email))
              (format #f "  (email ~a)" (dsl-string email)))
            (and phone
              (not (string-null? phone))
              (format #f "  (phone ~a)" (dsl-string phone)))
            (and (pair? link-fields)
              (format #f "  (links ~a)" (string-join link-fields " ")))))
     (dsl-fields 'address (persona-ref persona 'address-lines))
     (dsl-fields 'driver-licences (persona-ref persona 'driver-licenses))
     (dsl-fields 'summary (persona-ref persona 'short-intro))
     (dsl-skills (persona-ref persona 'skills))
     (dsl-languages (persona-ref persona 'languages))
     (dsl-entries 'job (persona-ref persona 'jobs))
     (dsl-entries 'education (persona-ref persona 'education))
     (dsl-fields 'interests (persona-ref persona 'interests-hobbies))
     (dsl-headings (persona-ref persona 'titles))
     (filter-map dsl-proficiency locales)
     (list (format #f "  (theme '~a)"
                   (persona-ref persona 'document-theme))))))

;; Render @var{persona} as a loadable @code{(iter-vitae persona)} module, in the
;; persona DSL: one form, so the file a wizard writes is the file the README
;; documents.  The optional @var{file} only appears in the comment that says
;; how to render the result.
(define* (persona-source persona #:optional (file "my-cv.scm")
                         #:key (locales '(en)))
  (let* ((locales (if (null? locales) '(en) locales))
         (fields (persona-fields persona locales)))
    (format #f ";;; ~a — persona for Iter Vitae
;;
;; Generated by `iter-vitae --init`.  This is ordinary Guile Scheme, written in
;; the persona DSL: change any value, add a `job' or a `bullet' by writing
;; another one, and re-render after every edit.
;;
;; Render it with:
;;   iter-vitae --locale ~a --file ~a --destination dist

(define-module (iter-vitae persona)
  #:declarative? #t
  #:use-module (iter-vitae dsl))

;; Optional portrait: a path relative to this file, or an https:// URL.
;; (picture \"portrait.jpg\")

(define-persona
~a)
"
            (translation-value (persona-ref persona 'display-name)
                               (car locales))
            (locale-code (car locales)) file
            (string-join fields "\n"))))

(define (count-label number singular plural)
  (format #f "~a ~a" number (if (= number 1) singular plural)))

(define (translation-value value locale)
  (cond
    ((string? value) value)
    ((or (not value) (null? value)) "")
    ((list? value)
     (cond
       ((assq locale value) (cdr (assq locale value)))
       ((assq 'all value) (cdr (assq 'all value)))
       ((pair? value) (cdr (car value)))
       (else "")))
    (else "")))

(define (show-locales locales)
  (section "🌐" "CV languages")
  (format #t "   ~a ~a\n" (grey "Selected:") (bold (locales-label locales)))
  (when (> (length locales) 1)
    (hint "Press Enter on a translated question to reuse the first language.")))

(define (print-summary persona file locales)
  (let ((primary (car locales)))
    (section "✅" "Review")
    (format #t "   ~a ~a\n"
            (grey "Name:")
            (bold (translation-value (persona-ref persona 'display-name)
                                     primary)))
    (format #t "   ~a ~a\n"
            (grey "Title:")
            (translation-value (persona-ref persona 'job-title) primary))
    (format #t "   ~a ~a\n"
            (grey "Languages:") (locales-label locales))
    (format #t "   ~a ~a\n"
            (grey "Look:") (persona-ref persona 'document-theme))
    (format #t "   ~a ~a, ~a, ~a\n"
            (grey "Contents:")
            (count-label (length (persona-ref persona 'jobs)) "job" "jobs")
            (count-label (length (persona-ref persona 'education))
                         "education entry" "education entries")
            (count-label (length (persona-ref persona 'languages))
                         "language" "languages"))
    (format #t "   ~a ~a\n" (grey "File:") (bold file))))

(define* (resolve-locales locales #:key (default 'en))
  (cond
    ((not locales) (ask-locales #:default default))
    ((string? locales)
     (let ((codes (parse-locales locales)))
       (or (and codes (map string->symbol codes))
         (error "Invalid --locales value; expected codes such as en,nl"))))
    ((list? locales)
     (let* ((value (string-join
                    (map (lambda (locale)
                           (string-downcase (locale-code locale)))
                         locales)
                    ","))
            (codes (parse-locales value)))
       (or (and codes (map string->symbol codes))
         (error "Invalid --locales value; expected codes such as en,nl"))))
    (else (error "Invalid --locales value" locales))))

;; Ask the questions, show a summary, then write the persona.  An existing file
;; is only replaced after an explicit yes, so a mistyped --file cannot destroy
;; a CV.  Input ending early (Ctrl-D) cancels without writing anything.
(define* (run-wizard #:key (file "./my-cv.scm") (locale 'en) locales)
  (newline)
  (display (bold "✨ Iter Vitae — let's build your CV"))
  (newline)
  (hint "You do not need to know Scheme; answer in plain text.")
  (hint "Press Enter to skip an optional question. Ctrl-C stops without saving.")
  (hint "You can build the CV in one language or several and translate as you go.")
  (let* ((provided? (and locales #t))
         (locales (resolve-locales locales #:default locale)))
    (when provided? (show-locales locales))
    (catch 'wizard-cancelled
           (lambda ()
             (let ((persona (collect-persona #:locales locales)))
               (print-summary persona file locales)
               (if (ask-yes-no (format #f "Write this CV to ~a?" file) #:default #t)
                 (if (and (file-exists? file)
                       (not (ask-yes-no
                             (format #f "~a already exists. Replace it?" file)
                             #:default #f)))
                   (begin
                     (format #t "~a\n" (yellow "Left the existing file untouched."))
                     #f)
                   (begin
                     (make-directories (dirname file))
                     (call-with-output-file file
                                            (lambda (port)
                                              (display (persona-source persona file
                                                                       #:locales locales)
                                                       port)))
                     (format #t "\n~a ~a\n"
                             (green "✔")
                             (bold (format #f "Saved your CV to ~a" file)))
                     (hint (format #f "Render it with: iter-vitae --locale ~a --file ~a --destination dist"
                                   (locale-code (car locales)) file))
                     (when (> (length locales) 1)
                       (hint (format #f "Render every translation at once with: iter-vitae --all-locales --file ~a --destination dist"
                                     file)))
                     file))
                 (begin
                   (format #t "~a\n" (yellow "Cancelled — nothing was written."))
                   #f))))
           (lambda args
             (display "\n")
             (format #t "~a\n" (yellow "Cancelled — nothing was written."))
             #f))))
