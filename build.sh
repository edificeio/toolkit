#!/bin/bash
if [ ! -e node_modules ]
then
  mkdir node_modules
fi
if [ -z ${USER_UID:+x} ]
then
  export USER_UID=1000
  export GROUP_GID=1000
fi
clean () {
  rm -rf node_modules
}
init () {
  docker-compose run --rm -u "$USER_UID:$GROUP_GID" node sh -c "npm rebuild node-sass --no-bin-links && npm install"
}
build () {
  #local extras=$1
  docker-compose run --rm -u "$USER_UID:$GROUP_GID" node sh -c "npm run start"
}
# watch () {
  # ToDo please can we have a watch ?
  # docker-compose run --rm -u "$USER_UID:$GROUP_GID" node sh -c "npm run dev:watch"
# }
publish () {
  LOCAL_BRANCH=`echo $GIT_BRANCH | sed -e "s|origin/||g"`
  docker-compose run --rm -u "$USER_UID:$GROUP_GID" node sh -c "npm publish --tag $LOCAL_BRANCH"
}
# Second publication of the same build on Nexus, under the new @edifice.io name
# (ENABLING-1454). nexus-rename.js is a Jenkins managed file copied next to
# package.json by the Jenkinsfile; it rewrites name and internal dependencies,
# and keeps the original in package.json.npmjs.
publishNexusNpm () {
  LOCAL_BRANCH=`echo $GIT_BRANCH | sed -e "s|origin/||g"`
  docker-compose run --rm -u "$USER_UID:$GROUP_GID" node sh -c "node nexus-rename.js" || return 1
  docker-compose run --rm -u "$USER_UID:$GROUP_GID" -e NPM_TOKEN node sh -c "npm publish --ignore-scripts --tag $LOCAL_BRANCH"
  local status=$?
  # Always give the workspace its npmjs package.json back
  docker-compose run --rm -u "$USER_UID:$GROUP_GID" node sh -c "node nexus-rename.js --restore"
  return $status
}
for param in "$@"
do
  case $param in
    clean)
      clean
      ;;
    init)
      init
      ;;
    build)
      build
      ;;
    publish)
      publish
      ;;
    publishNexusNpm)
      publishNexusNpm
      ;;
    *)
      echo "Invalid argument : $param"
  esac
  if [ ! $? -eq 0 ]; then
    exit 1
  fi
done