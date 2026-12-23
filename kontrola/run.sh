set -u
K=$PWD/kontrola; W=$RUNNER_TEMP/w; mkdir -p $W
BASE=6ea022dc97c5c655737c5d7c3d99c97049dcac11; FIX=2844beb31f241cb36629c151e086ec2e25d14d48
wt(){ git worktree add -q --detach $W/$1 $2; (cd $W/$1 && mix deps.get >/dev/null 2>&1); }
t(){ (cd $W/$1 && mix test 2>&1 | grep -E "^ +[0-9]+\) test|tests,|rror\)" | sed "s/^/[$1] /"); }
wt base $BASE; wt fix $FIX
for v in base fix; do echo "=== MATICE $v"; (cd $W/$v && mix compile --warnings-as-errors 2>&1 | tail -3; mix run $K/matice.exs) 2>&1 | tee $W/$v.txt; done
echo "=== FORMAT"; (cd $W/fix && mix format --check-formatted 2>&1 | head -20; echo "exit ${PIPESTATUS[0]}")
echo "=== TESTY"; t base; t fix
echo "=== BASE + nove testy"; wt bt $BASE; (cd $W/bt && git checkout -q $FIX -- test); t bt
echo "=== MUTACE bez klauzule bajtu"; wt m1 $FIX; (cd $W/m1 && perl -0pi -e 's/  # A decoded RFC 2231 parameter can hold.*?\n\n//s' lib/mail/parsers/rfc_2822.ex && git diff --stat); t m1
echo "=== MUTACE bez kontroly platnosti"; wt m2 $FIX; (cd $W/m2 && sed -i 's/if extended_value?(value), do: \(.*\), else: .*/_ = \&extended_value?\/1; \1/' lib/mail/parsers/rfc_2822.ex && git diff --stat); t m2
echo "=== SLOUCENI 231 233 236"; wt mg $FIX; (cd $W/mg; git config user.email k@example.invalid; git config user.name k; for n in 231 233 236; do git fetch -q https://github.com/andrewtimberlake/elixir-mail pull/$n/head && git merge -q --no-edit FETCH_HEAD || echo CONFLICT $n; done); t mg
exit 0
