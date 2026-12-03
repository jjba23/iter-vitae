;; iter-vitae
;;
;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

(define-module (iter-vitae prelude)
  #:declarative? #t
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-13)
  #:use-module (ice-9 binary-ports)
  #:use-module (rnrs bytevectors)
  #:use-module (ice-9 string-fun)
  #:use-module (ice-9 format)
  #:use-module (ice-9 match)
  #:use-module (ice-9 iconv)
  #:use-module (ice-9 textual-ports)
  #:use-module (ice-9 regex)
  #:use-module (ice-9 ftw)
  #:export (get-setting assq-ref-all-or-lang
                        log-info
                        log-error
                        log-message
                        log
                        mk-class
                        external-url
                        tel-url
                        format-date-range
                        locale-code
                        personal-link
                        personal-contact-value
                        persona-profile-picture
                        resolve-profile-picture
                        language-proficiency-label
                        language-proficiency-style
                        language-proficiency-summary
                        proficiency-phrase
                        language-line
                        document-zoom
                        document-zoom-attribute
                        job-title-link
                        build-asset-library
                        load-asset-library
                        asset-css
                        self-hosted-faces
                        font-base
                        decode-html-entities
                        plain-text
                        make-directories
                        delete-file-tree
                        temporary-directory))

;; A setting is taken from the persona module when it defines it, and from the
;; defaults module otherwise.  Missing bindings (a setting that exists in
;; neither module) yield #f instead of an unbound-variable error, so adding a
;; new setting to the renderer cannot break older personas or defaults.
(define-syntax-rule (get-setting setting)
  "Get a setting for iter-vitae, either from persona or from default values."
  (let* ((default (module-variable (resolve-module '(iter-vitae defaults))
                                   setting))
         (user-override (module-variable (resolve-module '(iter-vitae persona))
                                         setting)))
    (cond
      ((and user-override (variable-bound? user-override))
       (variable-ref user-override))
      ((and default (variable-bound? default))
       (variable-ref default))
      (else #f))))

;; for translatable fields, behave like assq-ref
;; but by ensuring if 'all is specified, it is
;; highest priority
;;
;; k is expected to be a symbol
(define-public (assq-ref-all-or-lang al k)
  (if (not (list? al))
      ""
      (cond
        ((not (equal? #f
                      (assq 'all al)))
         (assq-ref al
                   'all))
        ((not (equal? #f
                      (assq k al)))
         (assq-ref al k))
        (else ""))))

;; mk-class: Convert a list of symbols into a CSS `class` attribute value.
;;
;; This function takes a list of symbols representing CSS class names and
;; returns them as one space-separated, de-duplicated and sorted string.  If the
;; input is an empty list or `#f`, it returns an empty string, so an empty class
;; attribute stays valid.
(define* (mk-class xs)
  (cond
    ((or (not xs) (nil? xs))
     "")
    (else (string-join (sort (map symbol->string
                                  (delete-duplicates xs)) string<?) " "))))

;; The language tag used for the HTML `lang' attribute: symbols become their
;; name, and anything else is printed as a string.
(define (locale-code locale)
  (if (symbol? locale)
      (symbol->string locale)
      (format #f "~a" locale)))

;; Normalise a personal link into an absolute URL.  Values that already carry a
;; scheme (for example "https://example.org" or "mailto:") are kept as they
;; are; bare hosts get an https scheme.  Empty and non-string values are #f.
(define (external-url value)
  (let ((value (and value
                    (string? value)
                    (string-trim-both value))))
    (and value
         (not (string-null? value))
         (if (string-contains value "://")
             value
             (string-append "https://" value)))))

;; Dates in a persona are written with a readable `=>' range separator in
;; Scheme.  Visual themes show an en dash instead; the ATS theme normalizes it
;; further to a plain hyphen.  Empty and non-string values become an empty
;; string, so a missing date never prints "#f".
(define (format-date-range value)
  (if (and (string? value) (not (string-null? value)))
      (string-trim-both
       (regexp-substitute/global #f "[ \t]*=>[ \t]*" value
                                 'pre " – " 'post))
      ""))

;; Turn a phone number into a tel: URL, keeping digits and a leading plus.
(define (tel-url value)
  (let ((value (and value
                    (string? value)
                    (string-trim-both value))))
    (and value
         (not (string-null? value))
         (let ((number (string-filter (lambda (c)
                                        (or (char-numeric? c)
                                            (char=? c #\+)))
                                      value)))
           (and (not (string-null? number))
                (string-append "tel:" number))))))

;; Read the optional link behind the job title, normalized to an absolute URL.
;; Returns #f when the persona has no link, so themes can emit a plain title.
(define (job-title-link persona locale)
  (let ((links (assq-ref persona 'job-title-link)))
    (and (list? links)
         (external-url (assq-ref-all-or-lang links locale)))))

;; Read one entry of the persona's personal-links alist, or #f when absent or
;; empty.  Keeping the emptiness check here means callers never emit
;; "https://"-only anchors for links the persona did not configure.
(define (personal-link persona key)
  (let* ((links (assq-ref persona 'personal-links))
         (value (and links (assq-ref links key)))
         (value (and value
                     (string? value)
                     (string-trim-both value))))
    (and value (not (string-null? value)) value)))

;; The optional profile picture is a plain string: an http(s) URL, a data URI,
;; or a path relative to the persona file.  Themes decide whether to show it.
(define (persona-profile-picture persona)
  (let ((value (assq-ref persona 'profile-picture)))
    (and value
         (string? value)
         (let ((value (string-trim-both value)))
           (and (not (string-null? value)) value)))))

(define (profile-picture-mime path)
  (let ((path (string-downcase path)))
    (cond
      ((string-suffix? ".png" path) "image/png")
      ((or (string-suffix? ".jpg" path)
           (string-suffix? ".jpeg" path)) "image/jpeg")
      ((string-suffix? ".webp" path) "image/webp")
      ((string-suffix? ".gif" path) "image/gif")
      ((string-suffix? ".svg" path) "image/svg+xml")
      ((string-suffix? ".avif" path) "image/avif")
      (else #f))))

;; Guile 3.0 does not ship SRFI-207, and the project should not depend on
;; Guix's implementation just to inline a photograph.  This encoder is small,
;; dependency-free, and works on the bytevectors returned by binary ports.
(define base64-alphabet
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/")

(define (base64-encode bytevector)
  (let ((length (bytevector-length bytevector))
        (port (open-output-string)))
    (let loop ((index 0))
      (when (< index length)
        (let* ((remaining (- length index))
               (byte-0 (bytevector-u8-ref bytevector index))
               (byte-1 (and (> remaining 1)
                            (bytevector-u8-ref bytevector (+ index 1))))
               (byte-2 (and (> remaining 2)
                            (bytevector-u8-ref bytevector (+ index 2)))))
          (display (string-ref base64-alphabet
                               (ash byte-0 -2))
                   port)
          (display (string-ref base64-alphabet
                               (logior (ash (logand byte-0 3) 4)
                                       (if byte-1 (ash byte-1 -4) 0)))
                   port)
          (if byte-1
              (display (string-ref base64-alphabet
                                   (logior (ash (logand byte-1 15) 2)
                                           (if byte-2 (ash byte-2 -6) 0)))
                       port)
              (display "=" port))
          (if byte-2
              (display (string-ref base64-alphabet
                                   (logand byte-2 63))
                       port)
              (display "=" port))
          (loop (+ index 3)))))
    (get-output-string port)))

;; Turn a local image into a data URI so every rendered CV is self-contained.
;; Remote URLs and already-inlined images pass through.  Unknown schemes and
;; unsupported extensions fail loudly instead of producing a broken image.
(define* (resolve-profile-picture value #:optional (base-directory "."))
  (let ((value (and value
                    (string? value)
                    (string-trim-both value))))
    (and value
         (not (string-null? value))
         (let* ((lower (string-downcase value))
                (base-directory (or base-directory ".")))
           (cond
             ((string-prefix? "data:image/" lower) value)
             ((or (string-prefix? "https://" lower)
                  (string-prefix? "http://" lower)) value)
             ((string-contains value "://")
              (error "Profile picture must use http(s), data:image or a local path:"
                     value))
             (else
              (let* ((path (if (string-prefix? "/" value)
                               value
                               (in-vicinity base-directory value)))
                     (mime (profile-picture-mime path)))
                (unless mime
                  (error "Unsupported profile picture format; use PNG, JPEG, WebP, GIF, AVIF or SVG:"
                         path))
                (unless (file-exists? path)
                  (error "Profile picture not found:" path))
                (string-append "data:" mime ";base64,"
                               (base64-encode
                                (call-with-input-file path
                                  get-bytevector-all))))))))))

;; Resolve a numeric language level (1-5) to its localized label.  Returning
;; #f for an unknown level lets themes omit a cell instead of printing "#f".
(define* (language-proficiency-label persona locale level)
  (let* ((scale (and persona (assq-ref persona 'language-proficiency)))
         (labels (and (list? scale)
                      (assq-ref-all-or-lang scale locale))))
    (and (list? labels)
         (assoc-ref labels level))))

;; How a persona wants its languages shown: one column per skill (`table',
;; the default) or one line per language (`list').  A misspelt value is
;; refused instead of quietly printing the default: a CV is not the place to
;; find out that a setting had no effect.
(define (language-proficiency-style persona)
  (let ((style (and persona (assq-ref persona 'language-proficiency-style))))
    (cond ((eq? style 'list) 'list)
          ((or (not style) (eq? style 'table)) 'table)
          (else
           (error
            "Unknown language-proficiency-style; expected 'table or 'list:"
            style)))))

;; Collapse (label . level) pairs into one phrase: the level when every skill
;; agrees, otherwise the skills spelled out.  The ats theme and the compact
;; display both read this, so their wording cannot drift apart.
(define (proficiency-phrase pairs)
  (cond
    ((null? pairs) "")
    ((every (lambda (pair) (string=? (cdr (car pairs)) (cdr pair))) pairs)
     (cdr (car pairs)))
    (else
     (string-join (map (lambda (pair)
                         (format #f "~a: ~a" (car pair) (cdr pair)))
                       pairs)
                  "; "))))

;; The one level the compact display claims for a language: the middle of its
;; reading, speaking and writing scores, so a single outlier cannot decide the
;; claim in either direction.  #f when the persona gave no level at all.
(define* (language-proficiency-summary persona locale language)
  (let* ((proficiency (and (list? language)
                           (assq-ref language 'proficiency)))
         (levels (if (list? proficiency)
                     (sort (filter-map (lambda (column)
                                         (assq-ref proficiency column))
                                       '(reading speaking writing))
                           <)
                     '())))
    (and (pair? levels)
         (language-proficiency-label persona
                                     locale
                                     (list-ref levels
                                               (quotient (length levels) 2))))))

;; One language as a compact line: its name, then the level it claims.
(define* (language-line #:key locale persona language)
  (let ((level (language-proficiency-summary persona locale language)))
    `((strong ,(assq-ref-all-or-lang (assq-ref language 'name) locale))
      ,@(if level (list " – " level) '()))))

;; A CV that runs a page over is easier to shrink than to rewrite, so a
;; persona can zoom the whole document.  The value is the CSS zoom of the
;; document element: 1 is the design as drawn, a tenth below it prints at
;; ninety percent.  Outside this range the page stops being legible, so a typo
;; is refused rather than shipped to a recruiter.
(define (document-zoom zoom)
  (unless (and (number? zoom) (>= zoom 0.5) (<= zoom 1.5))
    (error "document-zoom must be a number between 0.5 and 1.5:" zoom))
  zoom)

;; The zoom a persona asks for, as an attribute list a theme splices into its
;; document element.  A page at the drawn size carries no inline style at all,
;; so an unscaled CV is byte-for-byte what it was before this setting existed.
(define (document-zoom-attribute persona)
  (let ((zoom (document-zoom (or (and persona
                                      (assq-ref persona 'document-zoom))
                                 1))))
    (if (= zoom 1)
        '()
        `((style ,(string-append "zoom: " (number->string zoom)))))))

;; Read one entry of the persona's personal-contact alist, or #f when absent.
(define (personal-contact-value persona key)
  (let* ((contact (assq-ref persona 'personal-contact))
         (value (and contact (assq-ref contact key)))
         (value (and value
                     (string? value)
                     (string-trim-both value))))
    (and value (not (string-null? value)) value)))

(define (log-message msg)
  (display (format #f "\n~a\n" msg)))

(define (log msg . args)
  (log-message (apply format
                      (append (list #f msg) args))))

(define (log-info msg . args)
  (log-message (format #f "~a"
                       (apply format
                              (append (list #f msg) args)))))

(define (log-error msg . args)
  (log-message (format #f "[error] ~a"
                       (apply format
                              (append (list #f msg) args)))))

(define* (build-asset-library files)
  (let* ((lib '()))
    (for-each (lambda (f)
                (let* ((file-contents (get-string-all (open-input-file f)))
                       (min-contents (cond
                                       ((string-suffix? ".css" f)
                                        (string-replace-substring
                                         file-contents "\n" ""))
                                       (else file-contents))))
                  (set! lib
                        (assoc-set! lib f min-contents)))) files) lib))

;; Files that themes embed in the generated page.
(define asset-names
  '("iter-vitae.olive.min.css"
    "fatum.olive.min.css"))

;; Load every theme asset from @var{resources}.  The directory is a parameter
;; rather than a hard-coded path so an installed copy can keep its assets in
;; the store while the caller's working directory is somewhere else.
(define* (load-asset-library #:optional (resources "resources"))
  (let ((resources (or resources "resources")))
    (build-asset-library
     (map (lambda (name)
            (in-vicinity (in-vicinity resources "css") name))
          asset-names))))

;; Read one theme stylesheet, with newlines removed.  Stylesheets are cached by
;; path, because a page renders the same stylesheet for every locale.
(define css-cache (make-hash-table))

(define* (asset-css name #:optional (resources "resources"))
  (let* ((resources (or resources "resources"))
         (path (in-vicinity (in-vicinity resources "css") name))
         (cached (hash-ref css-cache path)))
    (or cached
        (let ((css (call-with-input-file
                       path
                     (lambda (port)
                       (string-replace-substring (get-string-all port)
                                                 "\n"
                                                 "")))))
          (hash-set! css-cache path css)
          css))))

;;; ====== The faces a document is set in ======
;;;
;;; Work Sans, Source Serif 4 and JuliaMono: the three families Olive CSS names
;;; as its `font-sans', `font-serif' and `font-mono', all of them libre (SIL
;;; Open Font License 1.1) and all of them served from one base URL rather than
;;; asked of a font service.  A document therefore renders the same offline and
;;; tells no third party who read it.
;;;
;;; The default base is this project's own host of the files.  A persona that
;;; serves its own copies names another base, and a document that never loads
;;; them still reads: the utility classes fall back to the system's own sans,
;;; serif and monospace faces.
(define font-base
  (make-parameter "https://jointhefreeworld.org/static-assets/fonts/"))

;; One face per family, style and subset.  Work Sans and Source Serif 4 are
;; variable fonts, so a single file carries the whole weight axis; JuliaMono
;; ships static weights, hence two files split at 600.
(define font-face-specs
  '(("JuliaMono" normal "300 500" "juliamono-normal-latin.woff2")
    ("JuliaMono" normal "600 900" "juliamono-bold-latin.woff2")
    ("Work Sans" normal "100 900" "work-sans-normal-latin.woff2")
    ("Work Sans" italic "100 900" "work-sans-italic-latin.woff2")
    ("Source Serif 4" normal "200 900" "source-serif-4-normal-latin.woff2")
    ("Source Serif 4" italic "200 900" "source-serif-4-italic-latin.woff2")))

(define* (self-hosted-faces #:key (base #f))
  "The `@@font-face' block that declares the three families, each file
addressed from @var{base} -- the `font-base' parameter unless one is given."
  (let ((base (or base (font-base))))
    (string-join (map (lambda (spec)
                        (let ((family (list-ref spec 0))
                              (style (list-ref spec 1))
                              (weight (list-ref spec 2))
                              (file (list-ref spec 3)))
                          (format #f "@font-face {
  font-family: '~a';
  font-style: ~a;
  font-weight: ~a;
  font-display: swap;
  src: url('~a~a') format('woff2');
}
" family style weight base file)))
                      font-face-specs)
                 "\n")))

;; Convert a persona string that may contain the inline HTML documented in the
;; README into plain text.  The ATS theme uses this so tags and HTML entities
;; never reach a resume parser: `<em class="italic">x</em>' becomes `x' and
;; `&amp;' becomes `&'.  Strings are the only supported input; anything else is
;; treated as empty.
(define (decode-html-entities value)
  (if (not (string? value))
      ""
      (let ((entities '(("&nbsp;" . " ") ("&lt;" . "<")
                        ("&gt;" . ">") ("&quot;" . "\"")
                        ("&#39;" . "'") ("&apos;" . "'")
                        ("&ndash;" . "–") ("&mdash;" . "—")
                        ("&hellip;" . "…")
                        ("&lsquo;" . "‘") ("&rsquo;" . "’")
                        ("&ldquo;" . "“") ("&rdquo;" . "”")
                        ("&bull;" . "•") ("&middot;" . "·")
                        ("&minus;" . "−") ("&times;" . "×")
                        ("&copy;" . "©") ("&reg;" . "®")
                        ("&trade;" . "™") ("&deg;" . "°")
                        ("&euro;" . "€") ("&pound;" . "£")
                        ("&yen;" . "¥")
                        ;; Keep this one last so a literal `&amp;mdash;' is
                        ;; decoded exactly once, to the text `&mdash;'.
                        ("&amp;" . "&"))))
        (fold (lambda (entity text)
                (string-replace-substring text (car entity) (cdr entity)))
              value entities))))

(define (plain-text value)
  (if (not (string? value))
      ""
      (decode-html-entities
       ;; Only real tag-shaped text is removed.  A comparison such as
       ;; "latency < 50 > budget" must survive plain-text conversion.
       (regexp-substitute/global #f "</?[a-zA-Z][^>]*>" value
                                 'pre "" 'post))))

;; Create @var{path} and every missing parent, like `mkdir -p'.  This replaces
;; shelling out to mkdir, which broke on directory names containing spaces and
;; made the destination part of a shell command line.
(define (make-directories path)
  (let ((path (if (and (string-suffix? "/" path)
                       (> (string-length path) 1))
                  (string-drop-right path 1)
                  path)))
    (cond
      ((or (string-null? path)
           (string=? path ".")
           (string=? path "..")
           (string=? path "/")
           (file-exists? path))
       #t)
      (else
       (make-directories (dirname path))
       (mkdir path)))))

;; The platform's temporary directory.  TMPDIR is the POSIX convention; Windows
;; sets TEMP or TMP instead, and /tmp is the last-resort fallback.
(define (temporary-directory)
  (or (getenv "TMPDIR")
      (getenv "TEMP")
      (getenv "TMP")
      "/tmp"))

;; Delete a file or a directory tree without following symlinks.  This mirrors
;; `rm -rf' without going through a shell, so destinations are never parsed as
;; shell syntax.
(define (delete-file-tree path)
  (when (file-exists? path)
    (let ((type (stat:type (lstat path))))
      (cond
        ((eq? type 'directory)
         (for-each (lambda (entry)
                     (unless (member entry '("." ".."))
                       (delete-file-tree (in-vicinity path entry))))
                   (scandir path))
         (rmdir path))
        (else
         (delete-file path))))))
