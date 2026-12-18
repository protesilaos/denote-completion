;;; denote-completion.el ---  The `completion-at-point-functions' backends for Denote -*- lexical-binding: t -*-

;; Copyright (C) 2026  Free Software Foundation, Inc.

;; Author: Protesilaos <info@protesilaos.com>
;; Maintainer: Protesilaos <info@protesilaos.com>
;; URL: https://github.com/protesilaos/denote-completion
;; Version: 0.0.0
;; Package-Requires: ((emacs "28.1") (denote "4.3.0") (denote-data "0.1.1"))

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

;; The `completion-at-point-functions' backends for Denote.

;;; Code:

;; FIXME 2026-12-17: This works reliably with `corfu' but not with
;; `company' or the *Completions*.  I suspect it has to do with the
;; `completion-styles' because it happens when I am trying to match a
;; substring.

(require 'denote)
(require 'denote-data)

(defgroup denote-completion ()
  "The `completion-at-point-functions' backends for Denote."
  :group 'denote)

(defcustom denote-completion-prefix "@"
  "Prefix string for `denote-completion-link'.
The function `denote-completion-link-everywhere' triggers without a prefix."
  :group 'denote-completion
  :type 'string)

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
  (when (eq status 'finished)
    (when-let* ((file (expand-file-name string (denote-directory))))
      (delete-region delete-start delete-end)
      (denote-link
       file
       (denote-filetype-heuristics buffer-file-name)
       (denote-get-link-description file)
       id-only))))

(defun denote-completion--get-prefix ()
  "Return regular expression with `denote-completion-prefix' in front."
  (concat (regexp-quote denote-completion-prefix) "\\([^[:space:]]*\\)"))

(declare-function thing-at-point-looking-at "thingatpt" (regexp &optional distance))

(defun denote-completion--subr (id-only)
  "Subroutine to `denote-link' with ID-ONLY and `denote-completion-prefix'."
  (when-let* ((files (denote-completion--get-files))
              (_ (thing-at-point-looking-at (denote-completion--get-prefix)))
              (beginning-of-prefix (match-beginning 0))
              (beginning-of-input (match-beginning 1))
              (end-of-input (match-end 1)))
    (when (<= beginning-of-input (point) end-of-input)
      (list beginning-of-input end-of-input files
            :exclusive 'no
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
  (when-let* ((files (denote-completion--get-files))
              (bounds (bounds-of-thing-at-point 'word))
              (beginning (car bounds))
              (end (cdr bounds)))
    (list beginning end files
          :exclusive 'no
          :category 'denote-file
          :exit-function
          (lambda (string status)
            (denote-completion--subr-exit-function string status beginning (point) id-only)))))

;;;###autoload
(defun denote-completion-link-everywhere ()
  "A `completion-at-point-functions' for Denote.
Do a `denote-link' if `completion-at-point' is called with any text before point.

This is unlike `denote-completion-link', which relies on a prefix, as
noted in its documentation."
  (denote-completion--everywhere-subr nil))

;;;###autoload
(defun denote-completion-link-everywhere-id-only ()
  "Like `denote-completion-link-everywhere' for ID-ONLY links."
  (denote-completion--everywhere-subr :id-only))

(provide 'denote-completion)
;;; denote-completion.el ends here
