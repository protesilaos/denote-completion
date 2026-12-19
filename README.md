# Completion backends for Denote

This package defines `completion-at-point-functions` for Denote. They
can be used to insert a link at point in a manner that may feel more
natural than invoking the command `denote-link`.

The `denote-completion-link` triggers if the text it is completing
against starts with the `denote-completion-prefix` (the `@` by
default). The completion interface shows Denote file paths. Picking
one will create a Denote link to that file's identifier.

The `denote-completion-link-everywhere` is like the above except that
it does not need the `denote-completion-prefix`. Whether to use a
prefix or not is a matter of preference.

The functions `denote-completion-link-id-only` and
`denote-completion-link-everywhere-id-only` are the same as above
except the link they insert does not have a description. This is how
the `denote-link` command (and related) do it when a prefix argument
is provided.

By the way, I have explained the `completion-at-point-functions` here:

+ <https://protesilaos.com/codelog/2026-07-19-emacs-completion-at-point-functions/>
+ <https://protesilaos.com/codelog/2026-07-29-emacs-default-minibuffer-completion-overview/>
+ <https://protesilaos.com/codelog/2026-08-29-emacs-completion-preview-mode/>

## Sample configuration

```elisp
(use-package denote-completion
  :ensure t
  :config
  (add-hook 'completion-at-point-functions #'denote-completion-link))
```

## Sources

+ Package name (GNU ELPA): `denote-completion` (⚠️ Coming soon!!!)
+ Git repository: <https://github.com/protesilaos/denote-completion>
+ Backronym: DENOTE ... Completion Only Makes Pertinent Links
  Everywhere That Individuals Organise Notes.

