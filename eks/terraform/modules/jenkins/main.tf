# Jenkins on the deployer EC2 (installed by modules/deployer/scripts/deployer.sh). Configured over SSH:
#   /etc/eks-deploy.env        -> cluster, ECR, S3 and RDS settings read by eks/scripts/deploy-app.sh
#   /var/lib/jenkins/casc.yaml -> admin user, SonarQube server + token, the pipeline job (templates/jenkins-casc.yaml.tftpl)
# The job runs eks/Jenkinsfile on every push to var.branch (GitHub webhook, or polling every 2 min).
# SonarQube runs in Docker on the same host (UI on :9000). Create a token there, set sonar_token, apply again.

resource "random_password" "admin" {
  length  = 20
  special = false
}

locals {
  url = "http://${var.host}:8080/"

  # Extra plugins on top of the ones baked in by deployer.sh (adding them there would replace the EC2).
  # pipeline-stage-view: stage table on the job page | pipeline-graph-view: live stage graph per build
  extra_plugins = ["pipeline-stage-view", "pipeline-graph-view"]

  casc = templatefile("${path.module}/templates/jenkins-casc.yaml.tftpl", {
    admin_password = random_password.admin.result
    jenkins_url    = local.url
    job_name       = var.job_name
    repo_url       = var.repo_url
    branch         = var.branch
    sonar_token    = var.sonar_token
  })
}

resource "terraform_data" "setup" {
  triggers_replace = {
    instance_id = var.instance_id
    config      = sha1("${var.deploy_env}${local.casc}")
    plugins     = join(",", local.extra_plugins)
  }

  connection {
    type        = "ssh"
    host        = var.host
    user        = "ec2-user"
    private_key = var.private_key
    timeout     = "10m" # the instance may still be booting
  }

  provisioner "remote-exec" {
    inline = [
      "echo 'Waiting for user data (docker, kubectl, helm, Trivy, SonarQube, Jenkins)...'",
      "for i in $(seq 1 90); do [ -f /var/lib/eks-deployer-ready ] && break; sleep 10; done",
      "[ -f /var/lib/eks-deployer-ready ] || { sudo tail -30 /var/log/user-data.log; exit 1; }",
    ]
  }

  provisioner "file" {
    content     = var.deploy_env
    destination = "/tmp/eks-deploy.env"
  }

  provisioner "file" {
    content     = local.casc
    destination = "/tmp/casc.yaml"
  }

  provisioner "remote-exec" {
    inline = [
      "sudo install -m 0644 -o root -g root /tmp/eks-deploy.env /etc/eks-deploy.env",
      "sudo install -m 0600 -o jenkins -g jenkins /tmp/casc.yaml /var/lib/jenkins/casc.yaml",
      "rm -f /tmp/eks-deploy.env /tmp/casc.yaml",
      "echo 'Installing Jenkins plugins: ${join(" ", local.extra_plugins)}'",
      "for i in 1 2 3; do sudo java -jar /opt/jenkins-plugin-manager.jar --war /usr/share/java/jenkins.war --plugin-download-directory /var/lib/jenkins/plugins --plugins ${join(" ", local.extra_plugins)} && break; sleep 10; done",
      "sudo chown -R jenkins:jenkins /var/lib/jenkins/plugins",
      "sudo systemctl restart jenkins",
      "echo 'Waiting for Jenkins to start...'",
      "for i in $(seq 1 60); do curl -s -o /dev/null -w '%%{http_code}' http://localhost:8080/login | grep -q 200 && break; sleep 5; done",
      "curl -fsS -o /dev/null http://localhost:8080/login && echo 'Jenkins is up'",
      # The pipeline's SonarQube stage needs the server up (eks/scripts/ci/sonar-gate.sh polls it, no webhook needed)
      "echo 'Waiting for SonarQube...'",
      "for i in $(seq 1 90); do curl -s localhost:9000/api/system/status | grep -q '\"status\":\"UP\"' && break; sleep 5; done",
      "curl -s localhost:9000/api/system/status | grep -q '\"status\":\"UP\"' && echo 'SonarQube is up' || echo 'WARNING: SonarQube not up yet (check: sudo docker logs sonarqube)'",
    ]
  }
}
