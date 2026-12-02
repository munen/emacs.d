;;; mu4e-apple-mail-draft-test.el --- batch test  -*- lexical-binding: t -*-
;; Run: emacs --batch -l test/mu4e-apple-mail-draft-test.el
(require 'ert)
(require 'message)
(require 'cl-lib)

(defvar mu4e-compose-type nil)
(defconst ok/test-dir (file-name-directory (or load-file-name buffer-file-name)))

;; Load the defuns straight from the literate config.
(with-temp-buffer
  (insert-file-contents (expand-file-name "../configuration.org" ok/test-dir))
  (dolist (name '("ok/mu4e-html-to-plain-text"
                  "ok/mu4e-apple-mail-draft-to-plain-text"))
    (goto-char (point-min))
    (re-search-forward (concat "^ *(defun " (regexp-quote name) " "))
    (goto-char (match-beginning 0))
    (eval (read (current-buffer)) t)))

(defun ok/test-with-separator (raw)
  "Return RAW with its header/body blank line replaced by the separator."
  (with-temp-buffer
    (insert raw)
    (goto-char (point-min))
    (re-search-forward "^$")
    (replace-match mail-header-separator)
    (buffer-string)))

(defun ok/test-compose (raw)
  "Return the buffer text after running the hook on RAW as an edited draft."
  (with-temp-buffer
    (insert raw)
    (goto-char (point-min))
    (re-search-forward "^$")
    (replace-match mail-header-separator)
    (set-buffer-modified-p nil)
    (let ((mu4e-compose-type 'edit))
      (ok/mu4e-apple-mail-draft-to-plain-text))
    (should-not (buffer-modified-p))
    (buffer-string)))

(defun ok/test-fixture ()
  (with-temp-buffer
    (insert-file-contents (expand-file-name "apple-mail-draft.eml" ok/test-dir))
    (buffer-string)))

(defconst ok/test-expected
  (concat "Subject: Update: Trimates web hosting, email addresses and website
X-Apple-Base-Url: x-msg://18/
X-Universally-Unique-Identifier: 67CFE718-83D6-4F35-900A-BD618BB352D6
X-Apple-Mail-Remote-Attachments: YES
From: Alain M. Lafon <alain@200ok.ch>
X-Apple-Mail-Plain-Text-Draft: yes
X-Apple-Windows-Friendly: 1
Date: Wed, 2 Dec 2026 15:14:44 +0100
Message-Id: <28A53A3D-3DEE-4CA9-8C49-5F1612E67FB3@200ok.ch>
X-Uniform-Type-Identifier: com.apple.mail-draft
To: Kaitlyn Bock <kaitlynabock@gmail.com>,
 =?utf-8?Q?Nico_B=C3=A4rtsch?= <nico_baertsch@hotmail.com>
" mail-header-separator "
Hi everyone

Some updates: trimates ä now has its own hosting.

- a real mailbox
- a forward

Best,

Alain
"))

(ert-deftest ok/apple-mail-draft-qp ()
  (should (equal (ok/test-compose (ok/test-fixture)) ok/test-expected)))

(ert-deftest ok/apple-mail-draft-base64 ()
  (let* ((raw (ok/test-fixture))
         (start (string-match "^Content-Transfer-Encoding: quoted-printable" raw))
         (body-start (+ 2 (string-match "\n\n" raw start)))
         (body-end (string-match "\n--Apple-Mail=_A6245968-60D8-4CAA-9E39-29AB230B4C9C--" raw))
         (html (with-temp-buffer
                 (insert (substring raw body-start body-end))
                 (quoted-printable-decode-region (point-min) (point-max))
                 (buffer-string)))
         (b64 (base64-encode-string (string-to-unibyte html)))
         (raw (concat (substring raw 0 start)
                      "Content-Transfer-Encoding: base64"
                      (substring raw (+ start (length "Content-Transfer-Encoding: quoted-printable"))
                                 body-start)
                      b64 "\n" (substring raw body-end))))
    (should (string-match-p "base64" raw))
    (should (equal (ok/test-compose raw) ok/test-expected))))

(ert-deftest ok/plain-text-draft-untouched ()
  (let ((raw "Subject: Hi\nContent-Type: text/plain; charset=utf-8\n\nHello <br> there\n"))
    (should (equal (ok/test-compose raw) (ok/test-with-separator raw)))))

(ert-deftest ok/multipart-with-plain-text-untouched ()
  (let* ((raw (replace-regexp-in-string
               "charset=us-ascii\n\n"
               "charset=us-ascii\n\nHi everyone, real plain text\n"
               (ok/test-fixture) t t)))
    (should (string-match-p "real plain text" raw))
    (should (equal (ok/test-compose raw) (ok/test-with-separator raw)))))

(ert-deftest ok/not-edit-untouched ()
  (with-temp-buffer
    (insert (ok/test-fixture))
    (let ((before (buffer-string)) (mu4e-compose-type 'reply))
      (ok/mu4e-apple-mail-draft-to-plain-text)
      (should (equal (buffer-string) before)))))

(ert-run-tests-batch-and-exit)
