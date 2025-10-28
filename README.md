# Emacs package project-vars.el

This package provides the project-vars-mode minor mode which lets you automatically save and restore Emacs variable values on a per-project basis.

Example usage:

```common_lisp
(use-package project-vars
     :straight (project-vars :type git :host github :repo "dlyr/project-vars.el")
     :config
     (setq project-vars-tracked '(compile-command my/foo my/bar))
     (project-vars-mode 1))
```
Each time you switch projects (via `project-switch-project`, by opening a file in another project or by switching buffer), the current tracked variables’ values are saved for the old project and restored for the new one.

I personnaly use it with [cmake-integration](https://github.com/darcamo/cmake-integration/)

```common_lisp
(setq project-vars-tracked '(cmake-integration-current-target
                             cmake-integration-run-arguments
                             cmake-integration-configure-preset
                             cmake-integration-build-preset
                             cmake-integration-test-preset
                             cmake-integration-package-preset))
```
