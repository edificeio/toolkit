#!/usr/bin/env groovy
pipeline {
  agent any
    stages {
      stage('Init') {
        steps {
          checkout scm
          // .npmrc is untracked: drop any copy left by an interrupted Nexus publish
          sh 'rm -f .npmrc nexus-rename.js'
          sh './build.sh clean init'
        }
      }
      stage('Build') {
        steps {
          sh './build.sh build'
        }
      }
      stage('Publish Nexus') {
        steps {
          withCredentials([usernamePassword(credentialsId: 'nexus-npm-publish', usernameVariable: 'NEXUS_NPM_USR', passwordVariable: 'NEXUS_NPM_PSW')]) {
            configFileProvider([
              configFile(fileId: '.npmrc-infra-front-nexus', variable: 'NPMRC'),
              configFile(fileId: 'nexus-rename.js', variable: 'NEXUS_RENAME')
            ]) {
              sh 'cp $NPMRC .npmrc && cp $NEXUS_RENAME nexus-rename.js'
              // Nexus uses basic auth: NPM_TOKEN carries base64(user:password) for _auth;
              // set +x keeps it out of the log (Jenkins only masks the raw password)
              sh 'set +x; export NPM_TOKEN=$(printf "%s:%s" "$NEXUS_NPM_USR" "$NEXUS_NPM_PSW" | base64 | tr -d "\\n") && ./build.sh publishNexusNpm'
            }
          }
        }
        post {
          always {
            // The Nexus .npmrc reads ${NPM_TOKEN}: left in the workspace, it breaks the next
            // build's npm install (npm 6 fails on an undefined variable)
            sh 'rm -f .npmrc nexus-rename.js'
          }
        }
      }
    }
}
