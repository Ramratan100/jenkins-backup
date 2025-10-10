// Job DSL Seed Job
// Ye script saare jobs ko Git se restore karega

import jenkins.model.Jenkins
import hudson.model.FreeStyleProject
import javaposse.jobdsl.dsl.DslScriptLoader
import javaposse.jobdsl.plugin.JenkinsJobManagement

// Git repository se DSL scripts load karna
def gitRepo = 'git@your-git-server:company/jenkins-jobs.git'
def gitBranch = 'main'

// Folder structure restore karna
folder('Production') {
    displayName('Production Jobs')
    description('Production deployment jobs')
}

folder('Development') {
    displayName('Development Jobs')
    description('Development and testing jobs')
}

folder('Infrastructure') {
    displayName('Infrastructure Jobs')
    description('Infrastructure automation jobs')
}

// Example: Pipeline job restore
pipelineJob('Production/deploy-app') {
    description('Production deployment pipeline')
    
    parameters {
        stringParam('BRANCH', 'main', 'Git branch to deploy')
        choiceParam('ENVIRONMENT', ['prod', 'staging'], 'Target environment')
    }
    
    definition {
        cpsScm {
            scm {
                git {
                    remote {
                        url(gitRepo)
                        credentials('git-credentials')
                    }
                    branches('*/${BRANCH}')
                }
            }
            scriptPath('Jenkinsfile')
        }
    }
    
    triggers {
        cron('H 2 * * *')
    }
}

// Freestyle job example
freeStyleJob('Infrastructure/backup-job') {
    description('Daily backup job')
    
    scm {
        git {
            remote {
                url(gitRepo)
                credentials('git-credentials')
            }
            branch('main')
        }
    }
    
    steps {
        shell('/opt/scripts/backup.sh')
    }
    
    triggers {
        cron('H 1 * * *')
    }
    
    publishers {
        mailer('admin@company.com', false, true)
    }
}

// Multi-branch pipeline
multibranchPipelineJob('Development/feature-branches') {
    description('Automatically creates jobs for feature branches')
    
    branchSources {
        git {
            id('feature-branches')
            remote(gitRepo)
            credentialsId('git-credentials')
        }
    }
    
    orphanedItemStrategy {
        discardOldItems {
            numToKeep(10)
        }
    }
}

println "All DSL jobs have been processed successfully!"
