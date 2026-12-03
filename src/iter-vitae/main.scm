;; iter-vitae
;;
;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

(define-module (iter-vitae main)
  #:declarative? #t
  #:use-module (ice-9 getopt-long)
  #:use-module (iter-vitae defaults)
  #:use-module (iter-vitae prelude)
  #:use-module (iter-vitae renderer)
  #:use-module (iter-vitae wizard)
  #:export (main))

(define* (main #:key (args (command-line)))
  (let* ((option-spec '((locale (single-char #\l)
                                (value #t))
                        ;; The single-character options are the ones
                        ;; `--help' prints: a launcher, a README and a
                        ;; wizard that disagree about `-f' is a bug the user
                        ;; finds first.
                        (destination (single-char #\d)
                                     (value #t))
                        (resources (single-char #\r)
                                   (value #t))
                        (format (single-char #\F)
                                (value #t))
                        (zoom (single-char #\z)
                              (value #t))
                        (init (single-char #\i))
                        (all-locales)
                        (all-themes)
                        (locales (value #t))
                        (file (single-char #\f)
                              (value #t))))

         (options (getopt-long args option-spec))
         (file (option-ref options
                           'file #f))
         (destination (option-ref options
                                  'destination "./dist"))
         (resources (option-ref options
                                'resources #f))
         (format (option-ref options
                             'format "html"))
         ;; A scale is easier to try than to describe, so the flag takes a
         ;; number and the renderer decides whether the page can be read at
         ;; that size.
         (zoom (let ((value (option-ref options 'zoom #f)))
                 (and value
                      (or (string->number value)
                          (error "The --zoom option needs a number, e.g. --zoom 0.92:"
                                 value)))))
         (locale (option-ref options
                             'locale "en"))
         (locales (option-ref options 'locales #f))
         (all-locales? (option-ref options 'all-locales #f))
         (all-themes? (option-ref options 'all-themes #f))
         (init (option-ref options 'init #f)))
    (log-info
     "Iter Vitae: Generate an attractive, modern and customizable Curriculum Vitae/Resume")
    (if init
        (run-wizard #:file (or file "./my-cv.scm")
                    #:locale (string->symbol locale)
                    #:locales locales)
        (begin
          (unless file
            (error "The --file option is required (or use --init to create a persona)"))
          (render-curriculum #:locale (string->symbol locale)
                             #:destination destination
                             #:resources resources
                             #:format format
                             #:zoom zoom
                             #:all-locales? all-locales?
                             #:all-themes? all-themes?
                             #:file file)))))
