# HuJSON for Zed

<p align="center">
  <a href="https://github.com/ggfevans/zed-hujson/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/ggfevans/zed-hujson/ci.yml?branch=main&style=flat-square&label=CI" alt="CI status"></a>
  <a href="https://github.com/ggfevans/zed-hujson/releases/latest"><img src="https://img.shields.io/github/v/release/ggfevans/zed-hujson?style=flat-square" alt="Latest release"></a>
  <a href="https://github.com/ggfevans/tree-sitter-hujson/releases/latest"><img src="https://img.shields.io/github/v/release/ggfevans/tree-sitter-hujson?style=flat-square&label=grammar" alt="Grammar version"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue?style=flat-square" alt="License: MIT"></a>
  <a href="https://github.com/ggfevans/zed-hujson/actions/workflows/trivy.yml"><img src="https://img.shields.io/github/actions/workflow/status/ggfevans/zed-hujson/trivy.yml?branch=main&style=flat-square&label=security" alt="Security scan"></a>
  <a href="https://zed.dev/extensions?query=hujson"><img src="https://img.shields.io/badge/Zed-Extension-084CCF?style=flat-square&logo=zedindustries&logoColor=white" alt="Zed extension"></a>
</p>

A Zed extension providing syntax highlighting and editor support for HuJSON (Human JSON).
HuJSON is a superset of JSON defined by the JWCC (JSON With Commas and Comments) specification. It permits C-style line or block comments and trailing commas in objects or arrays. All valid JSON is valid HuJSON. It strictly rejects other syntax extensions like unquoted keys or single-quoted strings.
Unlike default JSON parsers that flag comments and trailing commas as syntax errors, this extension provides a valid Abstract Syntax Tree (AST). This preserves editor features like code folding, document symbols, and auto-formatting without throwing false error squiggles.

<p align="center">
  <img src="examples/zed-hujson-screenshot.png" alt="HuJSON syntax highlighting in Zed" width="800">
</p>

## Features

* Syntax highlighting via a dedicated Tree-sitter grammar
* File type association (.hujson, .jwcc)
* Automatic comment toggling (Cmd+/) for line and block comments
* Bracket matching and auto-closing pairs
* Document outline support for object key navigation
* A comment text object for Vim mode: after an operator, `gc` covers a whole comment block (`dgc` deletes it, `ygc` yanks it). On its own, `gc` is still Zed's comment toggle.
* Value redaction for private files, with keys left visible (opt-in, see [Redacting values](#redacting-values))

## Installation

HuJSON is published in the [Zed extension registry](https://zed.dev/extensions?query=hujson).

1. Open the Extensions view in Zed (Cmd+Shift+X, or **zed: extensions** from the command palette).
2. Search for **HuJSON**.
3. Click **Install**.

`.hujson` and `.jwcc` files highlight immediately. Zed keeps the extension up to date automatically.

To run an unreleased build from this repository instead, see [Local Testing](#local-testing).

## Grammar

The underlying parser lives at [ggfevans/tree-sitter-hujson](https://github.com/ggfevans/tree-sitter-hujson). It forks tree-sitter-json to allow optional trailing commas via the `commaSep` helper.

The extension pins this grammar by repository URL and commit hash in `extension.toml`. To update the pinned revision, change the `rev` value under `[grammars.hujson]` and run the [query check](#checks).

## Formatting

To enable format-on-save with [hujsonfmt](https://github.com/tailscale/hujson/tree/master/cmd/hujsonfmt), add the following to your Zed `settings.json`:

```json
{
  "languages": {
    "HuJSON": {
      "formatter": {
        "external": {
          "command": "hujsonfmt",
          "arguments": []
        }
      },
      "format_on_save": "on"
    }
  }
}
```

Install hujsonfmt with:

```bash
go install github.com/tailscale/hujson/cmd/hujsonfmt@latest
```

> **Note:** Zed extensions cannot yet register a default external formatter ([zed#31904](https://github.com/zed-industries/zed/issues/31904)). When that API lands, this extension will provide formatting out of the box with no manual config required.

## Redacting values

The extension tells Zed which parts of a HuJSON file are values. Zed hides them only when the file counts as private and redaction is turned on. Both are off for HuJSON by default. To enable it, add the following to your Zed `settings.json`:

```json
{
  "redact_private_values": true,
  "private_files": [
    "**/.env*", "**/*.pem", "**/*.key", "**/*.cert", "**/*.crt", "**/secrets.yml",
    "**/*.hujson", "**/*.jwcc"
  ]
}
```

Setting `private_files` replaces Zed's default list instead of adding to it, so keep the default entries shown above and any patterns of your own. To redact only certain files, such as Tailscale policies, use a narrower glob like `"**/policy.hujson"`.

String and number values appear as solid blocks, even with the cursor on them. Keys and comments stay readable. To read or check a value, temporarily set `redact_private_values` to `false`.

While the file has incomplete or invalid syntax, redaction is approximate, so don't rely on it while editing. A string you are still typing is hidden even before you close it, but so is a key you are still typing. A quote missing in the middle of a file can make the parser pair it with a quote on a later line, which can leave nearby values visible until the syntax is valid again.

## Compatibility

This extension registers the `hujson` grammar ID. It isolates tracking to `.hujson` and `.jwcc` files. It does not conflict with or override Zed's built-in `json` or `jsonc` grammars.

This extension is particularly useful for formats like Tailscale ACL policy files, which rely on HuJSON features that standard JSON parsers flag as syntax errors.

## Markdown code blocks

Fenced code blocks tagged `hujson` are highlighted inside Markdown documents with no extra setup. Zed matches the fence's info string to this extension by language name, so the Markdown grammar injects HuJSON highlighting for you — no `injections.scm` or grammar change required:

````markdown
```hujson
{
  // comments and trailing commas are highlighted here
  "name": "tailscale-acl",
  "hosts": { "server": "100.64.0.1", },
}
```
````

See [`examples/markdown-fence.md`](examples/markdown-fence.md) for a ready-to-open demo.

## Development

### Prerequisites

* Zed (stable or Preview)
* `git` — the query check clones the pinned grammar

> Grammar development (changing `grammar.js`, regenerating the parser with `tree-sitter-cli`) happens in the separate [ggfevans/tree-sitter-hujson](https://github.com/ggfevans/tree-sitter-hujson) repository. This repository consumes the pre-generated grammar, so no `tree-sitter-cli` is needed here.

### Checks

Check that every node name used in the Tree-sitter queries is a named node type in the pinned grammar's `node-types.json`. This does not validate field names, captures or overall query syntax:

```bash
./scripts/check-queries.sh
```

### Local Testing

If you have the registry version installed, uninstall it first so the dev build takes precedence.

1. Clone this repository:
   ```bash
   git clone https://github.com/ggfevans/zed-hujson.git
   ```
2. Open the command palette in Zed (Cmd+Shift+P) and run **zed: install dev extension**.
3. Select the repository root directory.
4. Open `examples/sample.hujson` to verify syntax highlighting and comment toggling.

Run **zed: reload extensions** from the command palette to apply changes.

### Publishing updates

The registry builds from the `extensions/hujson` submodule in [zed-industries/extensions](https://github.com/zed-industries/extensions). After tagging a release here, open a PR there that bumps the submodule to the release commit and updates `version` in `extensions.toml` to match `extension.toml`.

## AI Disclosure

This project was built with AI assistance. AI disclosure: see [AI_DISCLOSURE.md](./AI_DISCLOSURE.md).

## License

[MIT](LICENSE)
