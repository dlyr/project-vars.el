;;; project-vars.el --- Per-project variable tracking -*- lexical-binding: t; -*-

;; Author: David Vanderhaeghe (github@dlyr.fr)
;; Version: 0.1
;; Package-Requires: ((emacs "28.1"))
;; Keywords: project, convenience
;; URL: https://github.com/yourname/project-vars

;;; Commentary:
;;
;; project-vars-mode lets you automatically save and restore Emacs variable
;; values on a per-project basis.
;;
;; Example usage:
;;
;;   (use-package project-vars
;;     :straight (project-vars :type git :host github :repo "dlyr/project-vars.el")
;;     :config
;;     (setq project-vars-tracked '(compile-command my/foo my/bar))
;;     (project-vars-mode 1))
;;
;; Each time you switch projects (via `project-switch-project`,
;; by opening a file in another project or by switching buffer),
;; the current tracked variables’ values are saved for the old project
;; and restored for the new one.
;;
;; Their values persist across Emacs sessions.
;;

;;; Code:

(require 'project)

(defgroup project-vars nil
  "Save and restore variable values per project."
  :group 'convenience
  :prefix "project-vars-")

(defcustom project-vars-tracked nil
  "List of variables whose values should be tracked per project."
  :type '(repeat symbol)
  :group 'project-vars)

(defcustom project-vars-save-file
  (locate-user-emacs-file "project-vars-store.el")
  "File used to persist project variable data across Emacs sessions."
  :type 'file
  :group 'project-vars)

(defvar project-vars--store (make-hash-table :test 'equal)
  "Hash table mapping project roots to alists of (VAR . VALUE).")

(defvar project-vars--last-root nil
  "Root of the last active project. Used to detect project switches.")

(defun project-vars--current-root ()
  "Return the root directory of the current project, or nil."
  (when-let ((proj (project-current)))
    (expand-file-name (project-root proj))))

(defun project-vars--save-vars ()
  "Save tracked variable values for the current project."
  (when-let ((root project-vars--last-root))
    (let ((data (mapcar (lambda (sym)
                          (cons sym (symbol-value sym)))
                        project-vars-tracked)))
      (puthash root data project-vars--store))))

(defun project-vars--restore-vars ()
  "Restore tracked variable values for the current project."
  (when-let* ((root (project-vars--current-root))
              (data (gethash root project-vars--store)))
      (dolist (pair data)
        (when (boundp (car pair))
        (set (car pair) (cdr pair))))))

(defun project-vars--save-to-file ()
  "Persist `project-vars--store' to `project-vars-save-file'."
  (with-temp-file project-vars-save-file
    (let ((print-length nil)
          (print-level nil))
      (project-vars--save-vars)
      (prin1 project-vars--store (current-buffer)))))

(defun project-vars--load-from-file ()
  "Load `project-vars--store' from `project-vars-save-file', if it exists."
  (when (file-exists-p project-vars-save-file)
    (setq project-vars--store
          (with-temp-buffer
            (insert-file-contents project-vars-save-file)
            (read (current-buffer))))))

(defun project-vars--maybe-switch ()
  "Detect project switches and save/restore tracked variables."
  (let ((current (project-vars--current-root)))   
    (unless (equal current project-vars--last-root)
      ;; Save vars for old project
      (when project-vars--last-root
        (project-vars--save-vars))
      ;; Switch project
      (setq project-vars--last-root current)
      ;; Restore vars for new one
      (project-vars--restore-vars))))

;;;###autoload
(define-minor-mode project-vars-mode
  "Minor mode to automatically save and restore variables per project."
  :global t
  :group 'project-vars
  (if project-vars-mode
      (progn
        (project-vars--load-from-file)
        (project-vars--restore-vars)
        (add-hook 'find-file-hook #'project-vars--maybe-switch)
        (add-hook 'project-switch-project-hook #'project-vars--maybe-switch)
        (add-hook 'kill-emacs-hook #'project-vars--save-to-file)
        (add-hook 'buffer-list-update-hook #'project-vars--maybe-switch))

    (remove-hook 'find-file-hook #'project-vars--maybe-switch)
    (remove-hook 'project-switch-project-hook #'project-vars--maybe-switch)
    (remove-hook 'kill-emacs-hook #'project-vars--save-to-file)
    (remove-hook 'buffer-list-update-hook #'project-vars--maybe-switch)
    (project-vars--save-to-file)))

(provide 'project-vars)

;;; project-vars.el ends here
