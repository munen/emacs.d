# mu4e: open Apple Mail drafts as plain text

## Context

Drafts written by the imap-mail agent are single-part text/plain. When
munen continues such a draft in Apple Mail (Mac OS X Mail 16.0), Apple
Mail saves it as multipart/alternative with an empty text/plain part and
the real text only in a quoted-printable (or base64) text/html part,
even in plain-text mode (`X-Apple-Mail-Plain-Text-Draft: yes`). mu4e
opens a draft as the raw file, so editing it shows MIME boundaries and
encoded HTML.

## Approach

- New `ok/mu4e-apple-mail-draft-to-plain-text` in `mu4e-compose-mode-hook`,
  next to `ok/mu4e-strip-stale-mime-headers` in `configuration.org`.
- Acts only when `mu4e-compose-type` is `edit`, Content-Type is
  multipart/alternative, the text/plain part is empty/whitespace and a
  text/html part exists. Anything else (real plain text, org-mime drafts)
  stays untouched.
- Parse with `mm-dissect-buffer` on a temp buffer (Content-Type header +
  body), decode the HTML part with `mm-get-part` (QP/base64) and its
  charset, parse with `libxml-parse-html-region` (entities decoded) and
  walk the DOM: text nodes as is, `<br>` and the end of block elements
  (`div`, `p`, ...) as newlines. Collapse 3+ newlines, trim.
- Replace the body, remove Content-Type, Content-Transfer-Encoding and
  Mime-Version, keep the buffer's modified flag.
- Independent of hook order: the stale-header hook only touches
  text/plain Content-Types.

## Files

- `configuration.org` (function + prose)
- `test/mu4e-apple-mail-draft-test.el` (batch test, reads the defun
  from `configuration.org`)

## Verification

`emacs --batch -l test/mu4e-apple-mail-draft-test.el`: the real Apple
Mail draft (QP and base64 variants) becomes the expected plain body and
headers; a text/plain draft and a multipart draft with non-empty
text/plain stay unchanged.
