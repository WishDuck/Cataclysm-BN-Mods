format:
  dprint fmt

checkout new_branch:
  git fetch origin
  git checkout -b {{new_branch}} origin/master
