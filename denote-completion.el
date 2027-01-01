;;; denote-completion.el ---  The `completion-at-point-functions' backends for Denote -*- lexical-binding: t -*-

;; Copyright (C) 2026-2027  Free Software Foundation, Inc.

;; Author: Protesilaos <info@protesilaos.com>
;; Maintainer: Protesilaos <info@protesilaos.com>
;; URL: https://github.com/protesilaos/denote-completion
;; Version: 0.0.0
;; Package-Requires: ((emacs "28.1") (denote "4.3.0") (denote-data "0.1.3"))

;; This file is NOT part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; This package defines `completion-at-point-functions' for Denote.
;; They can be used to insert a link at point in a manner that may
;; feel more natural than invoking the command `denote-link'.
;;
;; The `denote-completion-link' triggers if the text it is completing
;; against starts with the `denote-completion-prefix' (the `@' by
;; default).  The completion interface shows Denote file paths.
;; Picking one will create a Denote link to that file's identifier.
;;
;; The `denote-completion-link-everywhere' is like the above except
;; that it does not need the `denote-completion-prefix'.  Whether to
;; use a prefix or not is a matter of preference.
;;
;; The functions `denote-completion-link-id-only' and
;; `denote-completion-link-everywhere-id-only' are the same as above
;; except the link they insert does not have a description.  This is
;; how the `denote-link' command (and related) do it when a prefix
;; argument is provided.
;;
;; By the way, I have explained the `completion-at-point-functions' here:
;;
;; + <https://protesilaos.com/codelog/2026-07-19-emacs-completion-at-point-functions/>
;; + <https://protesilaos.com/codelog/2026-07-29-emacs-default-minibuffer-completion-overview/>
;; + <https://protesilaos.com/codelog/2026-08-29-emacs-completion-preview-mode/>
;;
;; Finally, the most important information for using this package.
;; The backronym is: DENOTE ... Completion Only Makes Pertinent Links
;; Everywhere That Individuals Organise Notes.

;;; Code:

(require 'denote)
(require 'denote-data)

(defgroup denote-completion ()
  "The `completion-at-point-functions' backends for Denote."
  :group 'denote)

(defcustom denote-completion-prefix "@"
  "Prefix string for `denote-completion-link'.
To further test if the prefix is appropriate in the given context, use
the `denote-completion-prefix-predicate'.

The functions `denote-completion-link-everywhere' and
`denote-completion-link-everywhere-id-only' trigger without a prefix."
  :group 'denote-completion
  :package-version '(denote-completion . "0.1.0")
  :type 'string)

(defcustom denote-completion-prefix-predicate nil
  "Predicate function to determine if `denote-completion-prefix' is valid.
The function must accept two arguments, the `denote-completion-prefix'
and the buffer position at the start of the prefix.  It must then return
either nil, to signify that the prefix is not acceptable in the context,
or non-nil to allow completion to continue.

If this user option is set to any value beside a function, then it is
ignored.  In that case, only the `denote-completion-prefix' is checked
and it is accepted anywhere in the buffer."
  :group 'denote-completion
  :package-version '(denote-completion . "0.1.0")
  :type '(choice
          (const :tag "No extra check beside the prefix (default)" nil)
          (function :tag "Function to test if the prefix is accepted in the context")))

(defun denote-completion--get-files ()
  "Return files relative to the variable `denote-directory'."
  (let* ((directories (denote-directories))
         (single-dir-p (length= directories 1))
         (files (denote-data-get-files)))
    (mapcar
     (lambda (file)
       (if single-dir-p
           (file-relative-name file (car directories))
         file))
     files)))

(defun denote-completion--subr-exit-function (string status delete-start delete-end id-only)
  "The :exit-function of `denote-completion--subr'.
STRING is the completion candidate to act on, while STATUS has the
meaning described in Info node `(elisp) Completion Variables'.
DELETE-START and DELETE-END are buffer positions whose text is replaced
by `denote-link'.  ID-ONLY has the same meaning as in `denote-link'."
  (when-let* ((_ (and (eq status 'finished) string))
              (identifier (denote-retrieve-filename-identifier string))
              (path (denote-data-get-path identifier)))
    (delete-region delete-start delete-end)
    (denote-link
     path
     (denote-filetype-heuristics buffer-file-name)
     (denote-get-link-description path)
     id-only)))

(defun denote-completion--get-prefix ()
  "Return regular expression with `denote-completion-prefix' in front."
  (concat (regexp-quote denote-completion-prefix) "\\([^[:space:]]*\\)"))

(defun denote-completion--prefix-p (beginning-of-prefix)
  "Do what `denote-completion-prefix-predicate' describes.
If `denote-completion-prefix-predicate' is bound to a function, call it
with `denote-completion-prefix' and BEGINNING-OF-PREFIX as arguments and
return whatever it returns.  Else return non-nil."
  (if (functionp denote-completion-prefix-predicate)
      (funcall denote-completion-prefix-predicate denote-completion-prefix beginning-of-prefix)
    t))

(declare-function thing-at-point-looking-at "thingatpt" (regexp &optional distance))

(defun denote-completion--subr (id-only)
  "Subroutine to `denote-link' with ID-ONLY and `denote-completion-prefix'."
  (when-let* ((_ (thing-at-point-looking-at (denote-completion--get-prefix)))
              (beginning-of-prefix (match-beginning 0))
              (_ (denote-completion--prefix-p beginning-of-prefix))
              (beginning-of-input (match-beginning 1))
              (end-of-input (match-end 1))
              (files (denote-completion--get-files)))
    (when (<= beginning-of-input (point) end-of-input)
      (list beginning-of-input end-of-input files
            :category 'denote-file
            :exit-function
            (lambda (string status)
              (denote-completion--subr-exit-function string status beginning-of-prefix (point) id-only))))))

;;;###autoload
(defun denote-completion-link ()
  "A `completion-at-point-functions' for Denote.
Do a `denote-link' if `completion-at-point' is called while the point is
right after the `denote-completion-prefix'."
  (denote-completion--subr nil))

;;;###autoload
(defun denote-completion-link-id-only ()
  "Like `denote-completion-link' for ID-ONLY links."
  (denote-completion--subr :id-only))

(defun denote-completion--everywhere-subr (id-only)
  "Subroutine to `denote-link' with ID-ONLY and no `denote-completion-prefix'."
  (when-let* ((bounds (bounds-of-thing-at-point 'symbol))
              (beginning (car bounds))
              (end (cdr bounds))
              (files (denote-completion--get-files)))
    (list beginning end files
          :category 'denote-file
          :exit-function
          (lambda (string status)
            (denote-completion--subr-exit-function string status beginning (point) id-only)))))

;;;###autoload
(defun denote-completion-link-everywhere ()
  "A `completion-at-point-functions' for Denote.
Do a `denote-link' if `completion-at-point' is called with any text
before point.

This is unlike `denote-completion-link', which relies on a prefix, as
noted in its documentation."
  (denote-completion--everywhere-subr nil))

;;;###autoload
(defun denote-completion-link-everywhere-id-only ()
  "Like `denote-completion-link-everywhere' for ID-ONLY links."
  (denote-completion--everywhere-subr :id-only))

(provide 'denote-completion)
;;; denote-completion.el ends here
