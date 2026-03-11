
resource "random_id" "bucket_id" {
  byte_length = 4
}

# --- TARGET RESOURCES ---

resource "aws_s3_bucket" "guardian_target" {
  bucket        = "ai-guardian-test-bucket-${random_id.bucket_id.hex}"
  force_destroy = true
}

# --- CLOUDTRAIL & LOGGING ---

resource "aws_s3_bucket" "trail_logs" {
  bucket        = "ai-guardian-logs-${random_id.bucket_id.hex}"
  force_destroy = true
}

resource "aws_s3_bucket_policy" "trail_policy" {
  bucket = aws_s3_bucket.trail_logs.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.trail_logs.arn
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.trail_logs.arn}/AWSLogs/*"
        Condition = {
          StringEquals = { "s3:x-amz-acl" = "bucket-owner-full-control" }
        }
      }
    ]
  })
}

resource "aws_cloudtrail" "main" {
  name                          = "guardian-trail"
  s3_bucket_name                = aws_s3_bucket.trail_logs.id
  include_global_service_events = true
  is_multi_region_trail         = true
  depends_on                    = [aws_s3_bucket_policy.trail_policy]
}

# --- EVENT DETECTION (PHASE 1) ---

resource "aws_cloudwatch_event_rule" "s3_security_event" {
  name        = "detect-s3-misconfig"
  description = "Triggers on S3 changes"
  
  event_pattern = jsonencode({
    "source": ["aws.s3"],
    "detail-type": ["AWS API Call via CloudTrail"],
    "detail": {
      "eventSource": ["s3.amazonaws.com"],
      "eventName": [
        "PutBucketPublicAccessBlock",
        "DeletePublicAccessBlock"
      ]
    }
  })
}

# --- FINOPS WEEKLY TRIGGER (PHASE 5) ---

resource "aws_cloudwatch_event_rule" "weekly_finops_check" {
  name                = "weekly-finops-waste-check"
  description         = "Triggers the AI to look for wasted money every Monday"
  schedule_expression = "rate(7 days)" 
}

# --- IAM ROLES & POLICIES ---

resource "aws_iam_role" "lambda_brain_role" {
  name = "ai_guardian_lambda_role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_logs" {
  role       = aws_iam_role.lambda_brain_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_policy" "lambda_combined_permissions" {
  name        = "AI_Guardian_Combined_Policy"
  description = "Permissions for Bedrock, S3 Healing, SNS, and FinOps scanning"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "AllowBedrock"
        Effect   = "Allow"
        Action   = "bedrock:InvokeModel"
        Resource = "*"
      },
      {
        Sid      = "AllowS3HealingAndSNS"
        Effect   = "Allow"
        Action   = [
          "s3:PutBucketPublicAccessBlock",
          "s3:GetBucketPublicAccessBlock",
          "sns:Publish"
        ]
        Resource = [
          aws_s3_bucket.guardian_target.arn,
          aws_sns_topic.security_alerts.arn
        ]
      },
      {
        Sid      = "AllowFinOpsScanning"
        Effect   = "Allow"
        Action   = [
          "ec2:DescribeAddresses",
          "ec2:DescribeVolumes",
          "ce:GetCostAndUsage"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "attach_combined" {
  role       = aws_iam_role.lambda_brain_role.name
  policy_arn = aws_iam_policy.lambda_combined_permissions.arn
}

# --- LAMBDA CONFIGURATION (PHASE 2 & 3) ---

data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "lambda_function.py"
  output_path = "lambda_function.zip"
}

resource "aws_lambda_function" "ai_brain" {
  filename         = "lambda_function.zip"
  function_name    = "AI_Guardian_Brain"
  role             = aws_iam_role.lambda_brain_role.arn
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.12"
  timeout          = 60 # Increased for FinOps scanning tasks

  # PHASE 4: Passing the SNS ARN to the Python code
  environment {
    variables = {
      SNS_TOPIC_ARN = aws_sns_topic.security_alerts.arn
    }
  }
  
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
}

# --- EVENT TARGETS ---

resource "aws_cloudwatch_event_target" "lambda_target" {
  rule      = aws_cloudwatch_event_rule.s3_security_event.name
  target_id = "SendSecurityToAI"
  arn       = aws_lambda_function.ai_brain.arn
}

resource "aws_cloudwatch_event_target" "finops_target" {
  rule      = aws_cloudwatch_event_rule.weekly_finops_check.name
  target_id = "SendFinOpsToAI"
  arn       = aws_lambda_function.ai_brain.arn
}

resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ai_brain.function_name
  principal     = "events.amazonaws.com"
}

# --- NOTIFICATIONS (PHASE 4) ---

resource "aws_sns_topic" "security_alerts" {
  name = "ai-guardian-alerts"
}

variable "alert_email" {
  description = "The email address to receive AI Guardian alerts"
  type        = string
}
resource "aws_sns_topic_subscription" "email_target" {
  topic_arn = aws_sns_topic.security_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email  # <--- It now points to a variable
}