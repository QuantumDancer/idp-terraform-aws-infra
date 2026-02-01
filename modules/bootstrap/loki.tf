data "aws_region" "current" {}

# S3 Buckets for Loki Chunks and Ruler

# Note on force_destroy:
# This is enabled so that I can delete the bucket at any time, as this is a personal project.
# In the real world, this should be left at the default (false).
# trivy:ignore:AVD-AWS-0089 (LOW): Bucket has logging disabled
resource "aws_s3_bucket" "loki_chunks" {
  bucket_prefix = "${var.cluster_name}-loki-chunks-"
  force_destroy = true
}

# trivy:ignore:AVD-AWS-0089 (LOW): Bucket has logging disabled
resource "aws_s3_bucket" "loki_ruler" {
  bucket_prefix = "${var.cluster_name}-loki-ruler-"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "loki_chunks" {
  bucket = aws_s3_bucket.loki_chunks.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_public_access_block" "loki_ruler" {
  bucket = aws_s3_bucket.loki_ruler.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# trivy:ignore:AVD-AWS-0132 (HIGH): Bucket does not encrypt data with a customer managed key
resource "aws_s3_bucket_server_side_encryption_configuration" "loki_chunks" {
  bucket = aws_s3_bucket.loki_chunks.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# trivy:ignore:AVD-AWS-0132 (HIGH): Bucket does not encrypt data with a customer managed key
resource "aws_s3_bucket_server_side_encryption_configuration" "loki_ruler" {
  bucket = aws_s3_bucket.loki_ruler.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "loki_chunks" {
  bucket = aws_s3_bucket.loki_chunks.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_versioning" "loki_ruler" {
  bucket = aws_s3_bucket.loki_ruler.id

  versioning_configuration {
    status = "Enabled"
  }
}

# IAM Role (Pod Identity)

resource "aws_iam_role" "loki" {
  name = "${var.cluster_name}-loki"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "pods.eks.amazonaws.com"
        }
        Action = [
          "sts:AssumeRole",
          "sts:TagSession",
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy" "loki_s3" {
  name = "loki-s3-access"
  role = aws_iam_role.loki.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket",
        ]
        Resource = [
          aws_s3_bucket.loki_chunks.arn,
          "${aws_s3_bucket.loki_chunks.arn}/*",
          aws_s3_bucket.loki_ruler.arn,
          "${aws_s3_bucket.loki_ruler.arn}/*",
        ]
      }
    ]
  })
}

# Pod Identity Association

resource "aws_eks_pod_identity_association" "loki" {
  cluster_name    = var.cluster_name
  namespace       = "loki"
  service_account = "loki"
  role_arn        = aws_iam_role.loki.arn
}
