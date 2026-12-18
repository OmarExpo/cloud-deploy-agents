# setup/github.sh copies these into GitHub repository variables.

output "AWS_REGION" {
  value = var.region
}

output "AWS_STATE_BUCKET" {
  value = aws_s3_bucket.state.bucket
}

output "AWS_REGISTRY" {
  value = aws_ecr_repository.app.repository_url
}

output "AWS_PLAN_ROLE" {
  value = aws_iam_role.pipeline["plan"].arn
}

output "AWS_DEPLOY_ROLE" {
  value = aws_iam_role.pipeline["deploy"].arn
}

output "PROJECT" {
  value = var.project
}
