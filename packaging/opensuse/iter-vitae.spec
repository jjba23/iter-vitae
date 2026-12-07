# iter-vitae
#
# SPDX-License-Identifier: MIT
# Copyright © Josep Bigorra <jjbigorra@gmail.com>
#
# spec file for package iter-vitae
#
# Please submit bugfixes or comments via http://bugs.opensuse.org/
#

# Scheme sources plus a bash launcher: there is no compiled binary to
# debug, so the empty -debugsource package is skipped.
%global debug_package %{nil}

Name:           iter-vitae
Version:        1.0.4
Release:        0
Summary:        Resume and curriculum vitae generator written in Guile Scheme
License:        MIT
URL:            https://codeberg.org/jjba23/iter-vitae
Source0:        %{name}-%{version}.tar.gz
BuildRequires:  pkgconfig(guile-3.0)
BuildRequires:  guile-lib
BuildRequires:  veritas
Requires:       guile
Requires:       bash
Requires:       coreutils
Requires:       guile-lib

# NOTE: guile-lib is not packaged in openSUSE yet.  Build it first
# (from a devel project if needed) before this package.
# veritas is produced by the same packaging batch; build it first.

%description
Iter Vitae generates a resume or curriculum vitae from a CV described in
Guile Scheme. It follows a model-view-controller split, renders HTML with
themes and emits a printable document.

%prep
%autosetup -n %{name}-%{version}

# The launcher is a POSIX sh script; point it at the interpreter path
# openSUSE packages are expected to use instead of /usr/bin/env.
sed -i '1s|^#!%{_bindir}/env \(.*\)$|#!%{_bindir}/\1|' scripts/iter-vitae

%build
# Nothing to build: the program is Scheme sources plus a launcher, and
# the sources are byte-compiled during %install so that they land in
# the interpreter's compiled-module directory.

%install
# Both directories are asked of Guile's pkg-config file rather than
# assumed, so the modules land where this distribution's Guile looks
# for them.
SITE_DIR="%{buildroot}$(pkg-config --variable=sitedir guile-3.0)"
CCACHE_DIR="%{buildroot}$(pkg-config --variable=siteccachedir guile-3.0)"

mkdir -p "$SITE_DIR/iter-vitae" "$CCACHE_DIR/iter-vitae"
cp -r src/iter-vitae/. "$SITE_DIR/iter-vitae/"

# Byte-compile every module so that loading it does not compile it
# again on first use.
find "$SITE_DIR/iter-vitae" -name '*.scm' | while read -r scm_file; do
  rel_path="${scm_file#$SITE_DIR/}"
  go_file="$CCACHE_DIR/${rel_path%.scm}.go"
  mkdir -p "$(dirname "$go_file")"
  guild compile -L "$SITE_DIR" -o "$go_file" "$scm_file"
done

install -D -m 0755 scripts/iter-vitae %{buildroot}%{_bindir}/iter-vitae

# Upstream reads resources from the generic share/resources; several of
# these packages would clash there, so it moves under share/iter-vitae/.
sed -i 's|share/resources|share/iter-vitae/resources|g' %{buildroot}%{_bindir}/iter-vitae

install -d "%{buildroot}%{_datadir}/iter-vitae/resources"
cp -r resources/. "%{buildroot}%{_datadir}/iter-vitae/resources/"

%check
VERITAS_TEST_TYPE=unit VERITAS_RUN_BENCHMARKS=false guile --fresh-auto-compile -L ./src -L ./test -c '((@ (veritas runner) run-tests))'

%files
%license LICENSE
%doc README.org NEWS.org
%{_bindir}/iter-vitae
%dir %{_datadir}/guile
%dir %{_datadir}/guile/site
%dir %{_datadir}/guile/site/3.0
%{_datadir}/guile/site/3.0/iter-vitae
%dir %{_libdir}/guile
%dir %{_libdir}/guile/3.0
%dir %{_libdir}/guile/3.0/site-ccache
%{_libdir}/guile/3.0/site-ccache/iter-vitae
%dir %{_datadir}/iter-vitae
%{_datadir}/iter-vitae/resources

%changelog
* Mon Dec 07 2026 Josep Bigorra <jjbigorra@gmail.com> - 2.1.2
- Pin Guix master and the channel that carries jointhefreeworld 2.0.14, and relock the flake inputs.
* Thu Dec 03 2026 Josep Bigorra <jjbigorra@gmail.com> - 2.1.1
- The Albert Heijn entry of the bundled CV reads like a CV again: five one-sentence bullets in place of six that named internal systems, environment names and library details. They say what the work was — leading a Kotlin backend, landing an API contract change with the teams that consume it, rotating a database credential without downtime, owning the security baseline, raising the quality bar — and leave the architecture where it belongs. The shorter entry also lets the page be printed at 0.92 instead of 0.88, the same two A4 pages in English, Dutch and Spanish in slightly larger type; 0.93 was measured as the largest scale all three still fit in.
* Thu Dec 03 2026 Josep Bigorra <jjbigorra@gmail.com> - 2.1.0
- The wizard writes the DSL: iter-vitae --init now produces one define-persona form — (name (en "Ada")), a (job (name ...) (bullet ...)) per job, (language 'en "English" 5), (heading 'education (en "Studies")) — instead of a define per setting, so the file it hands you is the one the README documents. That needed the two fields the DSL still left as plain variables: (heading 'KEY ...) renames a section and (proficiency 'LOCALE label ...) relabels the five-level scale of one language, both lowered like every other field. Two smaller gaps the wizard found are closed as well: (skills ...) accepts a translated skill so a multilingual skill list keeps its languages, and the sub-field constructors take several values, which a translated job name needs. With the record carrying all of it, the renderer no longer needs its special case for titles and language-proficiency — the record is read first, a module binding that is not a procedure second, the defaults last — so a DSL file that still defines those two by hand, and every alist persona, keeps working.
* Thu Dec 03 2026 Josep Bigorra <jjbigorra@gmail.com> - 2.0.0
- The persona is written in a DSL now: one define-persona form per file, a (job ...) per job, a (language ...) per language, a (bullet ...) per line, a translation as a bare string for every locale or a locale form such as (nl "Nederlands"). Underneath there are records (<persona>, <entry>, <language>) and persona->settings lowers them to the settings alist the themes already read, so a persona file written before 2.0 renders the same document: the two bundled CVs were converted and diffed against their 1.9.1 output, fifteen documents each, and came out byte-identical. A helper returns fields and (fields ...) splices a computed list of them into a job or the persona, the DSL refuses an unknown field by name, and the renderer ignores the DSL's own procedure bindings so that an alist persona keeps working. The quick start, a new persona-DSL section and the field reference document both formats; the wizard still writes the alist one.
* Thu Dec 03 2026 Josep Bigorra <jjbigorra@gmail.com> - 1.9.1
- sift now formats and checks the tree: maak fmt writes the formatting, maak lint is the gate, both run inside the pinned shell, and CI runs the lint before the tests. sift is pinned in manifest.scm, so the version that formats a file is the version that checks it, and the rules live in sift.yaml with the three this tree cannot satisfy excluded and the reason written beside them. The whole tree was reformatted and everything the linter reported was fixed rather than silenced: bindings renamed so no initializer refers to the name it binds, single-branch if written as when, eq? on characters and numbers as char=? and eqv?, the three rules the personas and Guile's module-ref shorthand make unusable turned off with their reason, and a test spec that called delete-file-tree through a module that never exported it. No document renders differently.
* Thu Dec 03 2026 Josep Bigorra <jjbigorra@gmail.com> - 1.9.0
- A persona can now carry document-zoom, one CSS zoom on the document element between 0.5 and 1.5, so a CV that runs a page over is printed smaller instead of rewritten: the layout reflows, the page stays one A4 and --format pdf comes out with fewer pages. The new --zoom option takes the same number and wins over the persona, which is the quickest way to find the value to write down, and a value outside the range is refused before the destination is cleared. A page at the drawn size carries no inline style, so unscaled CVs are unchanged. The bundled CV uses 0.88, which brings its English, Dutch and Spanish renderings to two pages, and its headline now reads Senior DevOps Engineer.
* Thu Dec 03 2026 Josep Bigorra <jjbigorra@gmail.com> - 1.8.0
- language-proficiency-style shows the languages as one line each: a persona that sets it to 'list gets "Dutch – Full professional" instead of the reading, speaking and writing table, with the middle of the three scores as the level so an outlier in one skill cannot decide the claim. 'table stays the default and renders exactly as before, ats and --format text follow the setting, and a misspelt value is refused instead of silently printing the table. The bundled CV uses the compact style and gained the author's Albert Heijn role.
* Thu Dec 03 2026 Josep Bigorra <jjbigorra@gmail.com> - 1.7.1
- The README demo shows every theme: `scripts/generate-demo` reads its list from `(iter-vitae theme registry)` instead of carrying its own, so `lapis` is in the tour, the frame order and the counter follow that list, and a theme added to the registry without a label stops the script rather than silently missing the GIF.
* Thu Dec 03 2026 Josep Bigorra <jjbigorra@gmail.com> - 1.7.0
- A release that gives the CV a design: `fatum` is set as a warm editorial card -- one sans type scale, hairline rules drawn from one token, accent bullets, a 46rem measure -- follows the reader's `prefers-color-scheme`, prints from pinned light tokens, and fetches nothing but the three self-hosted faces. Every theme is now held to naming only classes its own stylesheet paints, so a pruned sheet can no longer drop a rule the page relies on; `-f` and `-d` work as the help text says.
* Thu Dec 03 2026 Josep Bigorra <jjbigorra@gmail.com> - 1.6.0
- The stylesheets a CV embeds are generated rather than downloaded: `maak olive-css' fetches the two sheets the pinned Olive CSS release (2.3.0) ships and keeps only the rules `src' reaches -- the themes' SXML attributes and the quoted lists they hand to `mk-class' -- so a theme inlines 6.5 KB instead of 2 MB, and a rendered CV is 26 KB of self-contained HTML rather than two megabytes.  The sheets come from a release tag rather than from a branch, and the build names any class the themes ask for that no sheet defines, refusing to write them while a class needs an opacity step Olive CSS does not generate.
* Wed Dec 02 2026 Josep Bigorra <jjbigorra@gmail.com> - 1.5.16
- The channel is pinned at jointhefreeworld 2.0.10, which carries guile-dokgen 0.23.8: a reference page asks for its manual's index once for the page rather than once per definition.
* Wed Dec 02 2026 Josep Bigorra <jjbigorra@gmail.com> - 1.5.15
- Every asset ~dokgen~ writes is copied beside the chapter, so a published API reference no longer 404s on ~dokgen-index.json~ and ~dokgen-mermaid.js~.
* Wed Dec 02 2026 Josep Bigorra <jjbigorra@gmail.com> - 1.5.14
- Builds against Guix master at ecbebf72 and the channel that carries jointhefreeworld 2.0.9; nothing else changed.
* Mon Nov 30 2026 Josep Bigorra <jjbigorra@gmail.com> - 1.5.13
- The release logic is one ritual, the same in every project: `maak release' writes the copies, the notes, the commit, the tag, the push and the release on the forge.
