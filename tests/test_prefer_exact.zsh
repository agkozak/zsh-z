# ZSHZ_PREFER_EXACT_MATCHES: prefer paths whose final component(s) match
# the query exactly over higher-ranking partial matches and non-exact
# common roots.

test_prefer_exact_off_by_default() {
  mkdir -p "$TESTDIR/github.com/git" "$TESTDIR/github.com/shellcheck"
  zshz_seed "$TESTDIR/github.com/git" 10 60
  zshz_seed "$TESTDIR/github.com/shellcheck" 100 60

  local out
  out=$(zshz -e git)
  assert_eq "$TESTDIR/github.com/shellcheck" "$out" \
    "with ZSHZ_PREFER_EXACT_MATCHES unset, highest frecency should still win"

  ZSHZ_PREFER_EXACT_MATCHES=0
  out=$(zshz -e git)
  assert_eq "$TESTDIR/github.com/shellcheck" "$out" \
    "with ZSHZ_PREFER_EXACT_MATCHES=0, highest frecency should still win"
}

test_prefer_exact_beats_higher_ranked_partial_match() {
  mkdir -p "$TESTDIR/github.com/git" \
           "$TESTDIR/github.com/zsh" \
           "$TESTDIR/github.com/shellcheck"
  zshz_seed "$TESTDIR/github.com/git" 10 60
  zshz_seed "$TESTDIR/github.com/zsh" 50 60
  zshz_seed "$TESTDIR/github.com/shellcheck" 100 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  local out
  out=$(zshz -e git)
  assert_eq "$TESTDIR/github.com/git" "$out" \
    "exact basename match should beat higher-ranked partial matches"

  zshz git
  assert_eq "$TESTDIR/github.com/git" "$PWD" \
    "jumping without -e should cd to the exact match"
}

test_prefer_exact_beats_non_exact_common_root() {
  mkdir -p "$TESTDIR/github.com/git" "$TESTDIR/github.com/shellcheck"
  zshz_seed "$TESTDIR/github.com" 1 60
  zshz_seed "$TESTDIR/github.com/git" 10 60
  zshz_seed "$TESTDIR/github.com/shellcheck" 100 60

  local out
  out=$(zshz -e git)
  assert_eq "$TESTDIR/github.com" "$out" \
    "without ZSHZ_PREFER_EXACT_MATCHES, common root should win"

  ZSHZ_PREFER_EXACT_MATCHES=1
  out=$(zshz -e git)
  assert_eq "$TESTDIR/github.com/git" "$out" \
    "exact match should beat a non-exact common root"
}

test_prefer_exact_ignores_prefix_suffix_and_interior_components() {
  mkdir -p "$TESTDIR/a/git-extra" \
           "$TESTDIR/a/mygit" \
           "$TESTDIR/a/git/sub" \
           "$TESTDIR/b/git"
  zshz_seed "$TESTDIR/a/git-extra" 100 60
  zshz_seed "$TESTDIR/a/mygit" 90 60
  zshz_seed "$TESTDIR/a/git/sub" 80 60
  zshz_seed "$TESTDIR/b/git" 10 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  local out
  out=$(zshz -e git)
  assert_eq "$TESTDIR/b/git" "$out" \
    "only an exact final-component match should be treated as exact"
}

test_prefer_exact_falls_back_when_no_exact_match() {
  mkdir -p "$TESTDIR/github.com/zsh" "$TESTDIR/github.com/shellcheck"
  zshz_seed "$TESTDIR/github.com/zsh" 50 60
  zshz_seed "$TESTDIR/github.com/shellcheck" 100 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  local out
  out=$(zshz -e git)
  assert_eq "$TESTDIR/github.com/shellcheck" "$out" \
    "when no exact match exists, normal frecency matching should apply"
}

test_prefer_exact_multiple_exact_matches_honor_frecency_rank_and_time() {
  mkdir -p "$TESTDIR/a/git" "$TESTDIR/b/git" "$TESTDIR/c/git" \
           "$TESTDIR/github.com/shellcheck"
  zshz_seed "$TESTDIR/a/git" 10 86400
  zshz_seed "$TESTDIR/b/git" 100 86400
  zshz_seed "$TESTDIR/c/git" 1 10
  zshz_seed "$TESTDIR/github.com/shellcheck" 5000 10

  ZSHZ_PREFER_EXACT_MATCHES=1
  assert_eq "$TESTDIR/b/git" "$(zshz -e git)" \
    "frecency should break ties among multiple exact matches"
  assert_eq "$TESTDIR/b/git" "$(zshz -re git)" \
    "-r should pick highest rank among exact matches"
  assert_eq "$TESTDIR/c/git" "$(zshz -te git)" \
    "-t should pick most recent among exact matches"
}

test_prefer_exact_multiple_exact_matches_common_root_and_uncommon() {
  mkdir -p "$TESTDIR/work/git/nested/git" "$TESTDIR/work/github/shellcheck"
  zshz_seed "$TESTDIR/work/git" 10 60
  zshz_seed "$TESTDIR/work/git/nested/git" 100 60
  zshz_seed "$TESTDIR/work/github/shellcheck" 500 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  assert_eq "$TESTDIR/work/git" "$(zshz -e git)" \
    "common root among exact matches should apply when ZSHZ_UNCOMMON is off"

  ZSHZ_UNCOMMON=1
  assert_eq "$TESTDIR/work/git/nested/git" "$(zshz -e git)" \
    "with ZSHZ_UNCOMMON=1, highest-ranked exact match should win"
}

test_prefer_exact_slash_query() {
  mkdir -p "$TESTDIR/a/github.com/git/sub" "$TESTDIR/a/mygithub.com/git"
  zshz_seed "$TESTDIR/a/github.com/git" 10 60
  zshz_seed "$TESTDIR/a/mygithub.com/git" 100 60
  zshz_seed "$TESTDIR/a/github.com/git/sub" 200 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  assert_eq "$TESTDIR/a/github.com/git" "$(zshz -e github.com/git)" \
    "slash query should require exact trailing path segments"
}

test_prefer_exact_multi_word_query() {
  mkdir -p "$TESTDIR/proj/git" "$TESTDIR/proj/github-tools" "$TESTDIR/other/git"
  zshz_seed "$TESTDIR/proj/git" 10 60
  zshz_seed "$TESTDIR/proj/github-tools" 100 60
  zshz_seed "$TESTDIR/other/git" 500 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  assert_eq "$TESTDIR/proj/git" "$(zshz -e proj git)" \
    "multi-word query should prefer exact match on the final search term"

  mkdir -p "$TESTDIR/dir/my project" "$TESTDIR/dir/my project-extra"
  zshz_seed "$TESTDIR/dir/my project" 10 60
  zshz_seed "$TESTDIR/dir/my project-extra" 100 60
  assert_eq "$TESTDIR/dir/my project" "$(zshz -e my project)" \
    "multi-word query should also match a directory name containing spaces"
}

test_prefer_exact_with_c_flag() {
  mkdir -p "$TESTDIR/here/github/git" \
           "$TESTDIR/here/github/shellcheck" \
           "$TESTDIR/elsewhere/git"
  zshz_seed "$TESTDIR/here/github/git" 10 60
  zshz_seed "$TESTDIR/here/github/shellcheck" 100 60
  zshz_seed "$TESTDIR/elsewhere/git" 500 60

  cd "$TESTDIR/here"
  ZSHZ_PREFER_EXACT_MATCHES=1
  assert_eq "$TESTDIR/here/github/git" "$(zshz -ce git)" \
    "-c should scope exact matching to subdirectories of PWD"
}

test_prefer_exact_with_trailing_slash() {
  mkdir -p "$TESTDIR/a/git/sub" "$TESTDIR/a/github/shellcheck"
  zshz_seed "$TESTDIR/a/git" 10 60
  zshz_seed "$TESTDIR/a/git/sub" 100 60
  zshz_seed "$TESTDIR/a/github/shellcheck" 200 60

  ZSHZ_TRAILING_SLASH=1
  ZSHZ_PREFER_EXACT_MATCHES=1
  assert_eq "$TESTDIR/a/git" "$(zshz -e 'git/')" \
    "query with trailing slash should still prefer exact match under ZSHZ_TRAILING_SLASH=1"
  assert_eq "$TESTDIR/a/git" "$(zshz -e git)" \
    "query without trailing slash should still prefer exact match under ZSHZ_TRAILING_SLASH=1"
}

test_prefer_exact_case_smart_and_ignore() {
  mkdir -p "$TESTDIR/github.com/Git" "$TESTDIR/github.com/shellcheck"
  zshz_seed "$TESTDIR/github.com/Git" 10 60
  zshz_seed "$TESTDIR/github.com/shellcheck" 100 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  ZSHZ_CASE=smart
  assert_eq "$TESTDIR/github.com/Git" "$(zshz -e git)" \
    "ZSHZ_CASE=smart with lowercase query should match exact case-insensitively"

  ZSHZ_CASE=ignore
  assert_eq "$TESTDIR/github.com/Git" "$(zshz -e git)" \
    "ZSHZ_CASE=ignore should match exact case-insensitively"
}

test_prefer_exact_case_default_prefers_case_sensitivity_first() {
  mkdir -p "$TESTDIR/github.com/shellcheck" \
           "$TESTDIR/Projects/Git" \
           "$TESTDIR/Projects/GitHub"
  zshz_seed "$TESTDIR/github.com/shellcheck" 100 60
  zshz_seed "$TESTDIR/Projects/Git" 10 60
  zshz_seed "$TESTDIR/Projects/GitHub" 200 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  ZSHZ_CASE=''
  assert_eq "$TESTDIR/github.com/shellcheck" "$(zshz -e git)" \
    "default ZSHZ_CASE should still prefer a case-sensitive partial match over a case-insensitive exact match"

  # Remove the only case-sensitive match; now case-insensitive exact must beat
  # case-insensitive partial.
  zshz -x "$TESTDIR/github.com/shellcheck"
  assert_eq "$TESTDIR/Projects/Git" "$(zshz -e git)" \
    "when falling back to case-insensitive matches, exact should beat partial"
}

test_prefer_exact_list_keeps_all_matches() {
  mkdir -p "$TESTDIR/github.com/git" \
           "$TESTDIR/github.com/zsh" \
           "$TESTDIR/github.com/shellcheck"
  zshz_seed "$TESTDIR/github.com/git" 10 60
  zshz_seed "$TESTDIR/github.com/zsh" 50 60
  zshz_seed "$TESTDIR/github.com/shellcheck" 100 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  local out
  out=$(zshz -l git)
  assert_contains "$TESTDIR/github.com/git" "$out" "-l should include exact match"
  assert_contains "$TESTDIR/github.com/zsh" "$out" "-l should still include partial match zsh"
  assert_contains "$TESTDIR/github.com/shellcheck" "$out" "-l should still include partial match shellcheck"
}

test_prefer_exact_completion_orders_exact_first() {
  mkdir -p "$TESTDIR/github.com/git" \
           "$TESTDIR/other/git" \
           "$TESTDIR/github.com/zsh" \
           "$TESTDIR/github.com/shellcheck"
  zshz_seed "$TESTDIR/github.com/git" 10 60
  zshz_seed "$TESTDIR/other/git" 20 60
  zshz_seed "$TESTDIR/github.com/zsh" 50 60
  zshz_seed "$TESTDIR/github.com/shellcheck" 100 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  local out
  local -a lines
  out=$(zshz -r --complete git)
  lines=( ${(f)out} )
  assert_eq "4" "${#lines}" "completion should still include all matches"
  assert_eq "$TESTDIR/other/git" "$lines[1]" "highest-ranked exact match should be first"
  assert_eq "$TESTDIR/github.com/git" "$lines[2]" "second exact match should be second"
  assert_eq "$TESTDIR/github.com/shellcheck" "$lines[3]" "highest-ranked partial match should follow exact matches"
  assert_eq "$TESTDIR/github.com/zsh" "$lines[4]" "remaining partial matches should stay in rank order"

  # Widget-collapsed multi-word completion (`z proj git<Tab>' -> `proj*git')
  mkdir -p "$TESTDIR/proj/git" "$TESTDIR/proj/github-tools"
  zshz_seed "$TESTDIR/proj/git" 10 60
  zshz_seed "$TESTDIR/proj/github-tools" 100 60
  out=$(zshz -r --complete 'proj*git')
  lines=( ${(f)out} )
  assert_eq "$TESTDIR/proj/git" "$lines[1]" \
    "widget-collapsed multi-word completion should place exact final-term match first"
  assert_eq "$TESTDIR/proj/github-tools" "$lines[2]" \
    "partial match should follow exact match in widget-collapsed completion"

  # Case-insensitive completion (ZSHZ_CASE=smart with lowercase query)
  mkdir -p "$TESTDIR/ci/Git" "$TESTDIR/ci/GitHub"
  zshz_seed "$TESTDIR/ci/Git" 5 60
  zshz_seed "$TESTDIR/ci/GitHub" 500 60
  ZSHZ_CASE=smart
  out=$(zshz -r --complete 'ci*git')
  lines=( ${(f)out} )
  assert_eq "$TESTDIR/ci/Git" "$lines[1]" \
    "case-insensitive completion should place exact match first"
  assert_eq "$TESTDIR/ci/GitHub" "$lines[2]" \
    "case-insensitive partial match should follow exact match"

  # Exact-only completion must still return exit status 0 in both CS and CI modes
  mkdir -p "$TESTDIR/solo/exactonly" "$TESTDIR/solo-ci/ExactOnlyCI"
  zshz_seed "$TESTDIR/solo/exactonly" 10 60
  zshz_seed "$TESTDIR/solo-ci/ExactOnlyCI" 10 60
  local rc
  ZSHZ_CASE=''
  out=$(zshz -r --complete exactonly)
  rc=$?
  assert_eq "0" "$rc" "case-sensitive exact-only completion must return exit status 0"
  assert_eq "$TESTDIR/solo/exactonly" "$out" \
    "case-sensitive exact-only completion should return the exact match"

  ZSHZ_CASE=smart
  out=$(zshz -r --complete exactonlyci)
  rc=$?
  assert_eq "0" "$rc" "case-insensitive exact-only completion must return exit status 0"
  assert_eq "$TESTDIR/solo-ci/ExactOnlyCI" "$out" \
    "case-insensitive exact-only completion should return the exact match"
}

test_prefer_exact_glob_query_is_matched_literally() {
  # Higher-ranked paths match the outer query glob (`*foo**', `*foo?*') without
  # matching a glob-expanded `*/foo*' or `*/foo?'; lower-ranked paths WOULD
  # match `*/foo*' / `*/foo?' if exact matching expanded globs.
  mkdir -p "$TESTDIR/a/xfoo" "$TESTDIR/a/foo-dir" \
           "$TESTDIR/a/xfoo1" "$TESTDIR/a/foo1"
  zshz_seed "$TESTDIR/a/xfoo" 200 60
  zshz_seed "$TESTDIR/a/foo-dir" 10 60
  zshz_seed "$TESTDIR/a/xfoo1" 100 60
  zshz_seed "$TESTDIR/a/foo1" 10 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  assert_eq "$TESTDIR/a/xfoo" "$(zshz -e 'foo*')" \
    "'*' in query must not treat wildcard matches as exact"
  assert_eq "$TESTDIR/a/xfoo1" "$(zshz -e 'foo?')" \
    "'?' in query must not treat wildcard matches as exact"
}

test_prefer_exact_root_path() {
  mkdir -p "$TESTDIR/foo"
  zshz_seed '/' 1 60
  zshz_seed "$TESTDIR/foo" 100 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  assert_eq '/' "$(zshz -e /)" \
    "exact match for / should prefer / over higher-ranked subdirectories"
}

test_prefer_exact_special_chars_in_path() {
  local exact="$TESTDIR/has[brackets]/git"
  local partial="$TESTDIR"'/has$dollar/github/shellcheck'
  mkdir -p "$exact" "$partial"
  zshz_seed "$exact" 10 60
  zshz_seed "$partial" 100 60

  ZSHZ_PREFER_EXACT_MATCHES=1
  assert_eq "$exact" "$(zshz -e git)" \
    "special characters in paths should work with exact match selection"

  local out
  local -a lines
  out=$(zshz -r --complete git)
  lines=( ${(f)out} )
  assert_eq "$exact" "$lines[1]" "special-char exact match should appear first in completion"
  assert_eq "$partial" "$lines[2]" "special-char partial match should follow in completion"
}
# vim: fdm=indent:ts=2:et:sts=2:sw=2:
