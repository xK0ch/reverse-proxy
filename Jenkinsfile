pipeline {
  agent any

  options {
    disableConcurrentBuilds()
    timestamps()
    buildDiscarder(logRotator(numToKeepStr: '20'))
  }

  stages {
    stage('Validate') {
      steps {
        sh 'docker compose -f docker-compose-reverse-proxy.yml config --quiet'
      }
    }

    stage('Deploy') {
      steps {
        sh 'docker compose -f docker-compose-reverse-proxy.yml up --build -d --remove-orphans'
      }
    }
  }

  post {
    always {
      sh 'docker image prune -f'
    }
  }
}
