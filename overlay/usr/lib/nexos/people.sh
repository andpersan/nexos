# Shared by nexos-helper and nexos-me: the list the sign-in screen reads
LIB=/var/lib/nexos
people() { # people <jq arguments>
  mkdir -p $LIB; exec 8> $LIB/.lock; flock 8; [ -s $LIB/people.json ] || echo '{}' > $LIB/people.json
  jq "$@" $LIB/people.json > $LIB/people.new && chmod 644 $LIB/people.new && mv $LIB/people.new $LIB/people.json; }
face() { # face <login> <emoji or nothing> <color>
  [[ "$3" =~ ^#[0-9a-fA-F]{6}$ ]] && [ "${#2}" -le 12 ] && ! [[ "$2" =~ [[:cntrl:]\"\\\<\>\&] ]] || return 1
  people --arg u "$1" --arg l "$2" --arg c "$3" '.[$u].look = $l | .[$u].color = $c'; }
