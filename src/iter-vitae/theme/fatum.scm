;; iter-vitae
;;
;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

(define-module (iter-vitae theme fatum)
  #:declarative? #t
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-13)
  #:use-module (iter-vitae prelude)
  #:export (fatum-html-template fatum-main-body))

;;; Commentary:
;;;
;;; Fatum sets a CV as a warm, editorial card: one type scale, one hairline
;;; weight, one accent, and nothing on the page that is not the persona's.
;;;
;;; The theme owns its stylesheet rather than assembling utility classes,
;;; because a CV is a fixed document: there is one name, one role, one column
;;; of entries.  Names, sizes and colours are tokens, so the screen rendering,
;;; the dark rendering and the printed sheet are the same design, and a rule
;;; that draws a line draws the same line everywhere.
;;;
;;; Everything the page needs is in the page: the only network references are
;;; the three self-hosted faces, so a rendered CV reads the same offline and
;;; tells no third party who opened it.
;;;
;;; Code:

;;; One hairline weight (`--fatum-rule`), one accent, and a type scale that
;;; prints: the tokens are what the light, dark and print renderings change,
;;; never the rules that use them.  Contrast of the body copy against the sheet
;;; is above 7:1 in both renderings.
(define fatum-styles
  "\
:root {
  color-scheme: light dark;
  --fatum-canvas: #f1eee8;
  --fatum-surface: #fffefc;
  --fatum-ink: #16181c;
  --fatum-text: #33373e;
  --fatum-muted: #5c6169;
  --fatum-accent: #7a5a1f;
  --fatum-rule: #e3ded2;
  --fatum-chip: #f7f4ec;
  --fatum-shadow: 0 1px 2px rgb(22 24 28 / 6%), 0 28px 56px -32px rgb(22 24 28 / 35%);
  --fatum-measure: 66ch;
}

@media (prefers-color-scheme: dark) {
  :root {
    --fatum-canvas: #0d0f13;
    --fatum-surface: #15171c;
    --fatum-ink: #f3f4f6;
    --fatum-text: #ccd0d7;
    --fatum-muted: #9aa1ac;
    --fatum-accent: #dfbc74;
    --fatum-rule: #2a2e36;
    --fatum-chip: #1d2027;
    --fatum-shadow: 0 1px 2px rgb(0 0 0 / 50%), 0 28px 56px -32px rgb(0 0 0 / 80%);
  }
}

html {
  background: var(--fatum-canvas);
  -webkit-text-size-adjust: 100%;
}

body {
  margin: 0;
  padding: 2.5rem 1.25rem;
  background: var(--fatum-canvas);
  color: var(--fatum-text);
  font-family: 'Work Sans', ui-sans-serif, system-ui, -apple-system, 'Segoe UI', sans-serif;
  font-size: 0.97rem;
  line-height: 1.62;
  -webkit-font-smoothing: antialiased;
}

/* A measure of roughly 78 characters: long enough for a technical CV, short
   enough that the eye does not lose the line when it comes back. */
.fatum-page {
  max-width: 46rem;
  margin: 0 auto;
  padding: 2.75rem 3rem 2.25rem;
  background: var(--fatum-surface);
  border-top: 3px solid var(--fatum-accent);
  box-shadow: var(--fatum-shadow);
  overflow-wrap: break-word;
}

/* ---- the header: who this is, and how to reach them ---- */

.fatum-header {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  gap: 1.5rem 2.5rem;
  padding-bottom: 1.4rem;
  border-bottom: 1px solid var(--fatum-rule);
}

.fatum-identity {
  display: flex;
  align-items: center;
  gap: 1.15rem;
  min-width: 0;
}

.fatum-who {
  display: flex;
  flex-direction: column;
  gap: 0.3rem;
  min-width: 0;
}

.fatum-name {
  margin: 0;
  color: var(--fatum-ink);
  font-size: 2.15rem;
  font-weight: 600;
  line-height: 1.06;
  letter-spacing: -0.024em;
}

.fatum-role {
  margin: 0;
  color: var(--fatum-accent);
  font-size: 0.98rem;
  font-weight: 500;
  text-decoration: none;
}

a.fatum-role:hover {
  text-decoration: underline;
  text-underline-offset: 0.18em;
}

.fatum-contact {
  display: flex;
  flex-direction: column;
  gap: 0.18rem;
  color: var(--fatum-muted);
  font-size: 0.84rem;
  text-align: right;
}

.fatum-contact a {
  color: inherit;
  text-decoration: none;
  border-bottom: 1px solid transparent;
}

.fatum-contact a:hover {
  border-bottom-color: currentColor;
}

.fatum-address {
  display: block;
}

.fatum-portrait {
  flex: 0 0 auto;
  width: 5.25rem;
  height: 5.25rem;
  border-radius: 9999px;
  object-fit: cover;
  box-shadow: 0 0 0 1px var(--fatum-rule), 0 0 0 5px var(--fatum-chip);
}

/* ---- sections: one label, one hairline, the same geometry every time ---- */

.fatum-section {
  margin-top: 1.85rem;
  break-inside: auto;
}

.fatum-section-title {
  display: flex;
  align-items: center;
  gap: 0.8rem;
  margin: 0 0 0.75rem;
  color: var(--fatum-accent);
  font-size: 0.72rem;
  font-weight: 700;
  letter-spacing: 0.14em;
  line-height: 1.2;
  text-transform: uppercase;
  break-after: avoid;
}

.fatum-section-title::after {
  content: '';
  flex: 1 1 auto;
  height: 1px;
  background: var(--fatum-rule);
}

.fatum-prose {
  max-width: var(--fatum-measure);
}

.fatum-prose p {
  margin: 0 0 0.55rem;
}

.fatum-prose p:last-child {
  margin-bottom: 0;
}

/* The Olive reset makes every element inherit its font, so the emphasis a
   persona writes in its own text is spelled out here: the em element and the
   documented italic class, a strong term in a bullet, and a code span in the
   monospaced face the rest of the page reserves for skill tags. */
.fatum-page em,
.fatum-page .italic {
  font-style: italic;
}

.fatum-page strong {
  color: var(--fatum-ink);
  font-weight: 600;
}

.fatum-page code {
  padding: 0.08em 0.3em;
  border-radius: 0.25rem;
  background: var(--fatum-chip);
  color: var(--fatum-text);
  font-family: 'JuliaMono', ui-monospace, monospace;
  font-size: 0.9em;
}

/* ---- entries ---- */

.fatum-entry {
  padding: 0.6rem 0;
  break-inside: avoid;
}

.fatum-entry + .fatum-entry {
  border-top: 1px solid var(--fatum-rule);
}

.fatum-entry-head {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  justify-content: space-between;
  gap: 0.15rem 1rem;
}

.fatum-position {
  margin: 0;
  color: var(--fatum-ink);
  font-size: 0.98rem;
  font-weight: 600;
  line-height: 1.35;
  letter-spacing: -0.008em;
}

.fatum-employer {
  font-weight: 500;
}

.fatum-date {
  color: var(--fatum-muted);
  font-size: 0.8rem;
  font-variant-numeric: tabular-nums;
  white-space: nowrap;
}

.fatum-place {
  margin: 0.1rem 0 0;
  color: var(--fatum-muted);
  font-size: 0.84rem;
}

.fatum-bullets {
  margin: 0.4rem 0 0;
  padding: 0;
  list-style: none;
}

.fatum-bullets li {
  position: relative;
  margin-top: 0.28rem;
  padding-left: 0.95rem;
  line-height: 1.55;
}

.fatum-bullets li::before {
  content: '';
  position: absolute;
  left: 0;
  top: 0.62em;
  width: 0.32rem;
  height: 0.32rem;
  border-radius: 9999px;
  background: var(--fatum-accent);
  opacity: 0.6;
}

/* ---- skills, licences, interests ---- */

.fatum-skills,
.fatum-plain {
  display: flex;
  flex-wrap: wrap;
  gap: 0.4rem;
  margin: 0;
  padding: 0;
  list-style: none;
}

.fatum-plain {
  gap: 0.35rem 1.5rem;
}

.fatum-skill {
  padding: 0.2rem 0.6rem;
  border: 1px solid var(--fatum-rule);
  border-radius: 9999px;
  background: var(--fatum-chip);
  color: var(--fatum-text);
  font-family: 'JuliaMono', ui-monospace, monospace;
  font-size: 0.78rem;
  font-weight: 500;
  line-height: 1.4;
}

/* ---- the language table: hairlines only, no banding ---- */

.fatum-table-wrap {
  overflow-x: auto;
}

.fatum-table {
  width: 100%;
  border-collapse: collapse;
  font-size: 0.88rem;
}

.fatum-table th {
  padding: 0 0.55rem 0.4rem;
  border-bottom: 1px solid var(--fatum-rule);
  color: var(--fatum-muted);
  font-size: 0.68rem;
  font-weight: 600;
  letter-spacing: 0.11em;
  text-align: left;
  text-transform: uppercase;
  white-space: nowrap;
}

.fatum-table td {
  padding: 0.45rem 0.55rem;
  border-bottom: 1px solid var(--fatum-rule);
}

.fatum-table tbody tr:last-child td {
  border-bottom: 0;
}

.fatum-table th:first-child,
.fatum-table td:first-child {
  padding-left: 0;
}

.fatum-table th:last-child,
.fatum-table td:last-child {
  padding-right: 0;
}

.fatum-table td:first-child {
  color: var(--fatum-ink);
  font-weight: 600;
}

/* ---- the footer: where else to find this person ---- */

.fatum-footer {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  justify-content: space-between;
  gap: 0.5rem 1.5rem;
  margin-top: 2rem;
  padding-top: 1rem;
  border-top: 1px solid var(--fatum-rule);
  color: var(--fatum-muted);
  font-size: 0.82rem;
}

.fatum-links {
  display: flex;
  flex-wrap: wrap;
  gap: 1.1rem;
  margin: 0;
  padding: 0;
  list-style: none;
}

.fatum-link,
.fatum-credit a {
  color: var(--fatum-accent);
  text-decoration: none;
}

.fatum-link:hover,
.fatum-credit a:hover {
  text-decoration: underline;
  text-underline-offset: 0.2em;
}

/* Narrow screens reflow the header.  The query is scoped to `screen' so a
   printed sheet keeps the two-column header and the right-aligned contact. */
@media screen and (max-width: 47.99rem) {
  body {
    padding: 1.25rem 0.75rem;
    font-size: 0.95rem;
  }

  .fatum-page {
    padding: 1.75rem 1.35rem;
    border-top-width: 2px;
  }

  .fatum-header {
    flex-direction: column;
    gap: 1.1rem;
  }

  .fatum-identity {
    align-items: flex-start;
  }

  .fatum-name {
    font-size: 1.7rem;
  }

  .fatum-portrait {
    width: 4.25rem;
    height: 4.25rem;
  }

  .fatum-contact {
    text-align: left;
  }
}

@media print {
  @page {
    size: A4;
    margin: 14mm 15mm;
  }

  /* The tokens are re-pinned for paper rather than for a dark screen. */
  :root {
    --fatum-ink: #111214;
    --fatum-text: #23252a;
    --fatum-muted: #55585f;
    --fatum-accent: #6b4f1b;
    --fatum-rule: #d6d3cb;
    --fatum-chip: #ffffff;
  }

  html {
    background: #fff;
    font-size: 10.5pt;
  }

  body {
    padding: 0;
    background: #fff;
    font-size: 0.95rem;
    line-height: 1.45;
    -webkit-print-color-adjust: exact;
    print-color-adjust: exact;
  }

  .fatum-page {
    max-width: none;
    margin: 0;
    padding: 0;
    background: #fff;
    border-top: 0;
    box-shadow: none;
  }

  .fatum-header {
    padding-bottom: 0.6rem;
    break-inside: avoid;
    break-after: avoid;
  }

  .fatum-name {
    font-size: 1.85rem;
  }

  .fatum-portrait {
    width: 3.6rem;
    height: 3.6rem;
    box-shadow: 0 0 0 1px #ccc;
  }

  .fatum-section {
    margin-top: 1.1rem;
  }

  .fatum-section-title {
    margin-bottom: 0.45rem;
    font-size: 0.74rem;
    letter-spacing: 0.12em;
  }

  .fatum-entry {
    padding: 0.35rem 0;
  }

  .fatum-entry + .fatum-entry {
    margin-top: 0.15rem;
  }

  .fatum-bullets li {
    margin-top: 0.15rem;
    line-height: 1.42;
  }

  .fatum-table {
    font-size: 0.85rem;
  }

  .fatum-table th {
    padding-bottom: 0.25rem;
  }

  .fatum-table td {
    padding: 0.25rem 0.55rem;
  }

  .fatum-footer {
    display: none;
  }

  a {
    color: inherit;
    text-decoration: none;
  }

  p,
  li {
    orphans: 2;
    widows: 2;
  }
}
")

(define* (fatum-html-template #:key title body locale persona resources)
  `("<!DOCTYPE html>" (html (@ (lang ,(locale-code locale))
                               ,@(document-zoom-attribute persona))
                            (head (meta (@ (charset "UTF-8")))
                                  (title ,title)
                                  (meta (@ (name "viewport")
                                           (content
                                            "width=device-width, initial-scale=1.0")))
                                  (style
                                   ,(self-hosted-faces))
                                  (style ,(asset-css "fatum.olive.min.css"
                                                     resources))
                                  (style ,fatum-styles))
                            (body (div (@ (class "fatum-page"))
                                       ,@body
                                       ,(page-footer #:persona persona
                                                     #:locale locale))))))

;;; One section is one label and the rules it draws, so every section shares
;;; the same geometry and a printed section never starts without its heading.
(define* (fatum-section #:key locale persona title-key body)
  (let ((title (assq-ref-all-or-lang
                (assq-ref (assq-ref persona 'titles) title-key)
                locale)))
    `((section (@ (class "fatum-section"))
               (h2 (@ (class "fatum-section-title")) ,title)
               ,@body))))

(define (footer-link persona key label)
  (let ((link (personal-link persona key)))
    (and link
         `(li (a (@ (class "fatum-link")
                     (target "_blank")
                     (rel "noopener noreferrer")
                     (href ,(external-url link)))
                 ,label)))))

(define* (page-footer #:key locale persona)
  `((footer (@ (class "fatum-footer"))
            (ul (@ (class "fatum-links"))
                ,@(filter-map (lambda (entry)
                                (footer-link persona
                                             (car entry)
                                             (cadr entry)))
                              '((blog "Blog")
                                (code "Code")
                                (linked-in "LinkedIn"))))
            (p (@ (class "fatum-credit"))
               "Made with "
               (a (@ (href "https://codeberg.org/jjba23/iter-vitae"))
                  "Iter Vitae")))))

(define* (render-profile-picture #:key locale persona)
  (let ((picture (persona-profile-picture persona)))
    (and picture
         `(img (@ (class "fatum-portrait")
                  (src ,picture)
                  (alt ,(plain-text
                         (assq-ref-all-or-lang (assq-ref persona
                                                          'display-name)
                                               locale)))
                  (width "96")
                  (height "96"))))))

(define* (render-display-name #:key locale persona)
  `(h1 (@ (class "fatum-name"))
       ,(assq-ref-all-or-lang (assq-ref persona
                                        'display-name) locale)))

(define* (render-job-title #:key locale persona)
  (let ((link (job-title-link persona locale))
        (title (assq-ref-all-or-lang (assq-ref persona
                                               'job-title) locale)))
    (if link
        `(a (@ (class "fatum-role")
               (href ,link))
            ,title)
        `(p (@ (class "fatum-role")) ,title))))

(define* (render-contact #:key locale persona)
  (let ((email (personal-contact-value persona 'emails))
        (phone (personal-contact-value persona 'phone-numbers)))
    `((div (@ (class "fatum-contact"))
            ,@(if email
                  `((a (@ (href ,(string-append "mailto:" email)))
                       ,email))
                  '())
            ,@(if phone
                  `((a (@ (href ,(tel-url phone))) ,phone))
                  '())
            ,@(map (lambda (address-line)
                     `(span (@ (class "fatum-address"))
                            ,(assq-ref-all-or-lang address-line locale)))
                   (assq-ref persona
                             'address-lines))))))

(define* (render-short-intro #:key locale persona)
  `((div (@ (class "fatum-prose"))
         ,@(map (lambda (intro-line)
                  `(p ,(assq-ref-all-or-lang intro-line locale)))
                (assq-ref persona
                          'short-intro)))))

(define* (render-skills #:key locale persona)
  (let ((skills (filter-map
                 (lambda (skill)
                   (let ((text (string-trim-both
                                (assq-ref-all-or-lang skill locale))))
                     (and (not (string-null? text)) text)))
                 (or (assq-ref persona 'skills) '()))))
    (if (null? skills)
        '()
        (fatum-section #:locale locale
                       #:persona persona
                       #:title-key 'skills
                       #:body `((ul (@ (class "fatum-skills"))
                                    ,@(map (lambda (skill)
                                             `(li (@ (class "fatum-skill"))
                                                  ,skill))
                                           skills)))))))

;;; A job and a degree print the same way: what it was, where, when, and what
;;; it involved.  One renderer means the two never drift apart.
(define* (render-entry #:key locale entry)
  (let ((place (string-trim-both
                (assq-ref-all-or-lang (assq-ref entry 'location)
                                      locale)))
        (details (assq-ref entry
                           'experience)))
    `((div (@ (class "fatum-entry"))
           (div (@ (class "fatum-entry-head"))
                (h3 (@ (class "fatum-position"))
                    ,(string-append
                      (assq-ref-all-or-lang (assq-ref entry
                                                       'position)
                                            locale)
                      ", ")
                    (span (@ (class "fatum-employer"))
                          ,(assq-ref-all-or-lang (assq-ref entry
                                                            'name)
                                                 locale)))
                (span (@ (class "fatum-date"))
                      ,(format-date-range
                        (assq-ref-all-or-lang (assq-ref entry
                                                         'time)
                                              locale))))
           ,@(if (string-null? place)
                 '()
                 `((p (@ (class "fatum-place")) ,place)))
           ,@(if (null? details)
                 '()
                 `((ul (@ (class "fatum-bullets"))
                       ,@(map (lambda (item)
                                `(li ,(assq-ref-all-or-lang item
                                                            locale)))
                              details))))))))

(define* (render-jobs #:key locale persona)
  (map (lambda (job)
         (render-entry #:locale locale
                       #:entry job))
       (assq-ref persona
                 'jobs)))

(define* (render-education #:key locale persona)
  (map (lambda (education)
         (render-entry #:locale locale
                       #:entry education))
       (assq-ref persona
                 'education)))

(define* (render-languages #:key locale persona)
  (if (eq? (language-proficiency-style persona) 'list)
      `((ul (@ (class "fatum-plain"))
            ,@(map (lambda (language)
                     `(li ,@(language-line #:locale locale
                                           #:persona persona
                                           #:language language)))
                   (assq-ref persona 'languages))))
      (let* ((titles (assq-ref persona 'titles))
             (title (lambda (key)
                      (assq-ref-all-or-lang (assq-ref titles key) locale)))
             ;; One proficiency per column, read from the same scale the
             ;; plain-text theme uses, so the two can never drift apart.
             (level (lambda (language column)
                      (language-proficiency-label
                       persona
                       locale
                       (assq-ref (assq-ref language 'proficiency) column)))))
        `((div (@ (class "fatum-table-wrap"))
               (table (@ (class "fatum-table"))
                      (thead (tr (th ,(title 'language-name))
                                 (th ,(title 'reading))
                                 (th ,(title 'speaking))
                                 (th ,(title 'writing))))
                      (tbody
                       ,@(map (lambda (language)
                                `(tr (td ,(assq-ref-all-or-lang
                                           (assq-ref language 'name)
                                           locale))
                                     (td ,(level language 'reading))
                                     (td ,(level language 'speaking))
                                     (td ,(level language 'writing))))
                              (assq-ref persona
                                        'languages)))))))))

(define* (render-driver-licenses #:key locale persona)
  `((ul (@ (class "fatum-plain"))
        ,@(map (lambda (driver-license)
                 `(li ,(assq-ref-all-or-lang driver-license locale)))
               (assq-ref persona
                         'driver-licenses)))))

(define* (render-interests-hobbies #:key locale persona)
  `((div (@ (class "fatum-prose"))
         ,@(map (lambda (interest-hobby)
                  `(p ,(assq-ref-all-or-lang interest-hobby locale)))
                (assq-ref persona
                          'interests-hobbies)))))

(define* (fatum-main-body #:key locale persona)
  `((header (@ (class "fatum-header"))
            (div (@ (class "fatum-identity"))
                 ,(render-profile-picture #:locale locale
                                          #:persona persona)
                 (div (@ (class "fatum-who"))
                      ,(render-display-name #:locale locale
                                            #:persona persona)
                      ,(render-job-title #:locale locale
                                         #:persona persona)))
            ,@(render-contact #:locale locale
                              #:persona persona))

    ,@(if (null? (or (assq-ref persona 'short-intro) '()))
          '()
          (fatum-section #:locale locale
                         #:persona persona
                         #:title-key 'short-intro
                         #:body (render-short-intro #:locale locale
                                                    #:persona persona)))

    ,@(render-skills #:locale locale
                     #:persona persona)

    ,@(if (null? (or (assq-ref persona 'jobs) '()))
          '()
          (fatum-section #:locale locale
                         #:persona persona
                         #:title-key 'work-experience
                         #:body (render-jobs #:locale locale
                                             #:persona persona)))

    ,@(if (null? (or (assq-ref persona 'education) '()))
          '()
          (fatum-section #:locale locale
                         #:persona persona
                         #:title-key 'education
                         #:body (render-education #:locale locale
                                                  #:persona persona)))

    ,@(if (null? (or (assq-ref persona 'languages) '()))
          '()
          (fatum-section #:locale locale
                         #:persona persona
                         #:title-key 'language
                         #:body (render-languages #:locale locale
                                                  #:persona persona)))

    ,@(if (null? (or (assq-ref persona 'driver-licenses) '()))
          '()
          (fatum-section #:locale locale
                         #:persona persona
                         #:title-key 'driver-license
                         #:body (render-driver-licenses #:locale locale
                                                        #:persona persona)))

    ,@(if (null? (or (assq-ref persona 'interests-hobbies) '()))
          '()
          (fatum-section #:locale locale
                         #:persona persona
                         #:title-key 'interests-hobbies
                         #:body (render-interests-hobbies #:locale locale
                                                          #:persona persona)))))
