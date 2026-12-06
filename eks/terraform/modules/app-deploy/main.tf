# First deploy of the app as part of "terraform apply", over SSH to the deployer EC2
# (after that, Jenkins deploys every git push - see the jenkins module and eks/Jenkinsfile):
#   1. upload app/, eks/k8s/ and eks/scripts/deploy-app.sh from your laptop (file provisioner = scp),
#      in the same layout as the git repo, so Jenkins runs the very same script from its checkout
#   2. run deploy-app.sh: docker build + push to ECR, AWS Load Balancer Controller, ConfigMap,
#      RDS Secret, Deployment, Service, Ingress (ALB), wait until the app answers
# It runs again when your local app source, the manifests, the script, the settings or the EC2 change.
# The root module calls this with depends_on on every other module, so it runs after the whole
# platform exists, and on destroy its Ingress cleanup runs before anything else is deleted.

locals {
  remote_dir = "/home/ec2-user/eks-deploy" # = repo root layout: app/, eks/k8s/, eks/scripts/

  # Hash of everything that ends up in the image or the cluster (bin/ and obj/ are build output)
  app_files = sort([for f in fileset(var.app_dir, "**") : f
  if !can(regex("^(bin|obj|\\.vs|\\.sonarqube|build-check)/", f))])
  deploy_hash = sha1(join(",", concat(
    [for f in local.app_files : filesha1("${var.app_dir}/${f}")],
    [for f in sort(fileset(var.k8s_dir, "*.yaml")) : filesha1("${var.k8s_dir}/${f}")],
    [filesha1(var.deploy_script)],
  )))
  image_tag = "tf-${substr(local.deploy_hash, 0, 12)}" # new source -> new tag -> pods roll

  ssh_connection = {
    type        = "ssh"
    host        = var.host
    user        = "ec2-user"
    private_key = var.private_key
  }
}

resource "terraform_data" "deploy" {
  triggers_replace = {
    deploy_hash = local.deploy_hash
    instance_id = var.instance_id
    deploy_env  = sha1(var.deploy_env) # cluster/ECR/S3/RDS settings (not Jenkins-only changes)
  }

  connection {
    type        = local.ssh_connection.type
    host        = local.ssh_connection.host
    user        = local.ssh_connection.user
    private_key = local.ssh_connection.private_key
    timeout     = "10m"
  }

  provisioner "remote-exec" {
    inline = [
      "rm -rf ${local.remote_dir} && mkdir -p ${local.remote_dir}/app ${local.remote_dir}/eks/k8s ${local.remote_dir}/eks/scripts",
    ]
  }

  # 1. copy the source and manifests (a trailing "/" copies the folder contents)
  provisioner "file" {
    source      = "${var.app_dir}/"
    destination = "${local.remote_dir}/app"
  }

  provisioner "file" {
    source      = "${var.k8s_dir}/"
    destination = "${local.remote_dir}/eks/k8s"
  }

  provisioner "file" {
    source      = var.deploy_script
    destination = "${local.remote_dir}/eks/scripts/deploy-app.sh"
  }

  # 2. build + deploy (first run ~5-8 min: the .NET image is built from scratch)
  provisioner "remote-exec" {
    inline = [
      "rm -rf ${local.remote_dir}/app/bin ${local.remote_dir}/app/obj ${local.remote_dir}/app/.sonarqube",
      "sudo bash ${local.remote_dir}/eks/scripts/deploy-app.sh ${local.image_tag}",
    ]
  }

  depends_on = [terraform_data.ingress_cleanup]
}

# "terraform destroy" first deletes the Ingress over SSH, so the AWS Load Balancer Controller removes the
# ALB and its security groups. Terraform doesn't know about them and they would block deleting the VPC.
# Kept separate from terraform_data.deploy so a redeploy doesn't delete the ALB.
# It is destroyed while everything it needs still exists, because the root module's depends_on makes
# this module depend on vpc/eks/rds/deployer/jenkins (EKS API access, CoreDNS, NAT, LB controller role).
resource "terraform_data" "ingress_cleanup" {
  input = local.ssh_connection

  provisioner "remote-exec" {
    when       = destroy
    on_failure = continue

    connection {
      type        = self.input.type
      host        = self.input.host
      user        = self.input.user
      private_key = self.input.private_key
    }

    inline = [
      "sudo systemctl stop jenkins || true", # no new deploy while tearing down
      "echo '==> Deleting the Ingress (the LB controller removes the ALB, up to a few minutes)'",
      "kubectl delete ingress sample-app -n sample-app --ignore-not-found --wait --timeout 8m && echo 'ALB removed' || echo 'WARNING: Ingress not deleted - delete the sampleapp-eks load balancer by hand (DEPLOYMENT_STEPS.md, Troubleshooting)'",
      "helm uninstall aws-load-balancer-controller -n kube-system --wait --timeout 3m || true",
    ]
  }
}
