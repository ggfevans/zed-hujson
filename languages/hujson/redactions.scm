; Values to hide while screen sharing. Keys stay visible; string and
; number values (IPs, tags, secrets in policy files) are redacted.
(pair
  value: (number) @redact)

(pair
  value: (string) @redact)

(array
  (number) @redact)

(array
  (string) @redact)
