; Values Zed hides in private files, when the file matches `private_files`
; and `redact_private_values` is on. Keys stay visible; string and number
; values (IPs, tags, secrets in policy files) are redacted.
(pair
  value: (number) @redact)

(pair
  value: (string) @redact)

(array
  (number) @redact)

(array
  (string) @redact)

; A bare root value (the whole document is one string or number).
(document
  (number) @redact)

(document
  (string) @redact)

; Values left loose by error recovery while a file is mid-edit, e.g. inside
; an array that is not closed yet. Keeps completed values hidden while typing.
; Tradeoff: a bare string under ERROR may be an unfinished key, which is then
; hidden too; a query cannot tell the two apart. A string still missing its
; closing quote has no string node at all, so it stays visible until closed.
(ERROR
  (number) @redact)

(ERROR
  (string) @redact)
