;; iter-vitae
;;
;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;;; Commentary:
;;
;; A second, fictional persona, written in the persona DSL.  Every name,
;; employer, address and detail below is invented: use this file as a template
;; when you write your own CV, and as the source of the demo in
;; assets/iter-vitae-demo.gif.
;;
;; Regenerate the demo with:
;;
;;   guix shell -m manifest.scm ungoogled-chromium imagemagick font-dejavu \
;;       -- ./scripts/generate-demo
;;
;; See populus/joe.scm for a real, multilingual CV with three locales.
;;
;;; Code:

(define-module (iter-vitae persona)
  #:declarative? #t
  #:use-module (iter-vitae dsl))

;; The labels of the five-level scale are the defaults' for English, Dutch and
;; Spanish, so this file does not repeat them.

(define-persona
 ;; Optional: a portrait makes the visual themes feel more personal.  Use a
 ;; square image around 400-600 px, either a local PNG/JPEG/WebP/SVG or an
 ;; https:// URL.  Local paths are relative to this file; the renderer embeds
 ;; the image in the HTML so the CV remains a single, self-contained file.
 ;;
 ;; (picture "../assets/portrait.jpg")

 (name "Robin Vega")
 (title (en "Platform Engineer 🛠️")
        (nl "Platform Engineer 🛠️")
        (es "Ingeniera de Plataforma 🛠️"))
 (title-link "https://en.wikipedia.org/wiki/Platform_engineering")
 (email "robin@example.org")
 (phone "+31 612 345 678")
 (links (blog "example.org/blog")
        (code "codeberg.org/robinvega")
        (linked-in "linkedin.com/in/robinvega"))
 (address "2311 AB Leiden")
 (address (en "The Netherlands")
          (nl "Nederland")
          (es "Países Bajos"))
 (driver-licences (en "Category B (vehicles up to 3.5 t)")
                  (nl "Categorie B (voertuigen tot 3,5 t)")
                  (es "Categoría B (vehículos hasta 3,5 t)"))

 (summary (en "Platform engineer who likes boring infrastructure: reproducible builds, small images, declarative configuration and pipelines that fail loudly instead of silently.")
          (nl "Platform engineer met een voorkeur voor saaie infrastructuur: reproduceerbare builds, kleine images, declaratieve configuratie en pipelines die luid falen in plaats van stil.")
          (es "Ingeniera de plataforma a la que le gusta la infraestructura aburrida: builds reproducibles, imágenes pequeñas, configuración declarativa y pipelines que fallan con claridad."))
 (summary (en "I write my CV in Scheme, version it in git, and let continuous integration publish it whenever I learn something new.")
          (nl "Ik schrijf mijn cv in Scheme, beheer het in git en laat continuous integration het publiceren zodra ik iets nieuws leer.")
          (es "Escribo mi cv en Scheme, lo versiono en git y dejo que la integración continua lo publique cada vez que aprendo algo nuevo."))

 ;; The strings are the whole story here, so one skill list is enough; a Lisp
 ;; persona would add a string, not another nested alist.
 (skills "Guile Scheme" "Kubernetes" "Terraform" "Go" "PostgreSQL" "CI/CD")

 (language 'en (translation (en "🇬🇧 English")
                            (nl "🇬🇧 Engels")
                            (es "🇬🇧 Inglés"))
           5 5 5)
 (language 'nl (translation (en "🇳🇱 Dutch")
                            (nl "🇳🇱 Nederlands")
                            (es "🇳🇱 Neerlandés"))
           5 4 4)
 (language 'es (translation (en "🇪🇸 Spanish")
                            (nl "🇪🇸 Spaans")
                            (es "🇪🇸 Español"))
           4 4 3)

 (job (name "Northwind Analytics")
      (location (en "Amsterdam, The Netherlands")
                (nl "Amsterdam, Nederland")
                (es "Ámsterdam, Países Bajos"))
      (position (en "Platform Engineer")
                (nl "Platform Engineer")
                (es "Ingeniera de Plataforma"))
      (time (en "March 2022 => present")
            (nl "Maart 2022 => heden")
            (es "Marzo 2022 => presente"))
      (bullet (en "Migrated 40 services from hand-managed servers to a GitOps pipeline (<code>Guix</code> + Kubernetes) with reproducible builds and instant rollbacks.")
              (nl "Migreerde 40 services van handmatig beheerde servers naar een GitOps-pipeline (<code>Guix</code> + Kubernetes) met reproduceerbare builds en directe rollbacks.")
              (es "Migré 40 servicios de servidores gestionados a mano a un pipeline GitOps (<code>Guix</code> + Kubernetes) con builds reproducibles y rollbacks instantáneos."))
      (bullet (en "Cut build times from 22 minutes to 4 with a content-addressed cache and remote workers."))
      (bullet (en "Wrote the internal runbook generator that turns incident retrospectives into executable checklists.")))

 (job (name "Blue Harbour Logistics")
      (location (en "Rotterdam, The Netherlands")
                (nl "Rotterdam, Nederland")
                (es "Róterdam, Países Bajos"))
      (position (en "Site Reliability Engineer")
                (nl "Site Reliability Engineer")
                (es "Ingeniera de Fiabilidad"))
      (time (en "June 2018 => February 2022")
            (nl "Juni 2018 => Februari 2022")
            (es "Junio 2018 => Febrero 2022"))
      (bullet (en "Introduced service level objectives and error budgets for a fleet of 120 APIs."))
      (bullet (en "Automated release notes and changelogs, replacing a weekly manual meeting."))
      (bullet (en "Reduced cloud spend by 31% by right-sizing instances and deleting orphaned storage.")))

 (education (name "Delft University of Technology")
            (location (en "Delft, The Netherlands")
                      (nl "Delft, Nederland")
                      (es "Delft, Países Bajos"))
            (position (en "MSc Computer Science")
                      (nl "MSc Computerwetenschappen")
                      (es "Máster en Informática"))
            (time (en "September 2016 => August 2018")
                  (nl "September 2016 => Augustus 2018")
                  (es "Septiembre 2016 => Agosto 2018"))
            (bullet (en "Specialised in distributed systems; thesis on incremental build graphs for declarative deployments.")
                    (nl "Gespecialiseerd in gedistribueerde systemen; scriptie over incrementele build-graphs voor declaratieve deployments.")
                    (es "Especialización en sistemas distribuidos; tesis sobre grafos de build incrementales para despliegues declarativos."))
            (bullet "Coursework: Go, Rust, distributed systems, formal verification"))

 (education (name "Hogeschool Leiden")
            (location "Leiden, The Netherlands")
            (position (en "BSc Information Technology")
                      (nl "Bachelor Informatica")
                      (es "Grado en Informática"))
            (time (en "September 2012 => July 2016")
                  (nl "September 2012 => Juli 2016")
                  (es "Septiembre 2012 => Julio 2016"))
            (bullet (en "Graduated with honours; built the student association's ticketing system."))
            (bullet "Coursework: Java, SQL, GNU/Linux, networking"))

 (interests (en "Restoring old bicycles, long-distance cycling and mapping every repair in Org mode.")
            (nl "Oude fietsen restaureren, lange fietstochten maken en elke reparatie in Org mode bijhouden.")
            (es "Restaurar bicicletas antiguas, hacer rutas largas en bicicleta y documentar cada reparación en Org mode."))
 (interests (en "Playing bass in a small jazz trio 🎸.")
            (nl "Basspelen in een klein jazztrio 🎸.")
            (es "Tocar el bajo en un pequeño trío de jazz 🎸."))

 (theme 'fatum))
