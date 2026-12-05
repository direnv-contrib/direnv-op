# Changelog

## [0.4.0](https://github.com/direnv-contrib/direnv-op/compare/v0.3.1...v0.4.0) (2026-12-05)


### ⚠ BREAKING CHANGES

* use_op_item takes an item reference, op://vault/item, instead of vault/item, and an item without a vault is no longer searched in every vault. A failed read no longer leaves the variables from earlier arguments in the same call set.

### Features

* batch secret reads into one op call and take op:// item references ([25fc100](https://github.com/direnv-contrib/direnv-op/commit/25fc10095b9e4322b532ac55065de85c9c142173))

## [0.3.1](https://github.com/direnv-contrib/direnv-op/compare/v0.3.0...v0.3.1) (2026-11-09)


### Bug Fixes

* **ci:** merge with the App token so main gets its CI run ([#7](https://github.com/direnv-contrib/direnv-op/issues/7)) ([1b58db7](https://github.com/direnv-contrib/direnv-op/commit/1b58db7797d6f202666082b998917d0bd4715f06))

## [0.3.0](https://github.com/direnv-contrib/direnv-op/compare/v0.2.0...v0.3.0) (2026-10-27)


### Features

* add a Home Manager module ([7beab8d](https://github.com/direnv-contrib/direnv-op/commit/7beab8d492ff30ed096aa96015b41b030180a47b))

## [0.2.0](https://github.com/direnv-contrib/direnv-op/compare/v0.1.0...v0.2.0) (2026-10-26)


### Features

* name a secret after its field, like direnv-aws ([ba0bb57](https://github.com/direnv-contrib/direnv-op/commit/ba0bb57d104c136e8ec960d9da2067d3ee86c2aa))
* use a field that looks like a variable name as it is ([e7e8df2](https://github.com/direnv-contrib/direnv-op/commit/e7e8df284f58c14e1ec9cc9db74d436bb6c53017))

## [0.1.0](https://github.com/direnv-contrib/direnv-op/compare/v0.0.1...v0.1.0) (2026-10-26)


### Features

* add use_op_secret and use_op_item direnv helpers ([bf6280c](https://github.com/direnv-contrib/direnv-op/commit/bf6280c7273c36a858ace54b2e9bf6755d02539b))
