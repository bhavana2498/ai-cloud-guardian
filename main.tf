resource "random_id" "bucket_id" {
  byte_length = 4
}

resource "aws_s3_bucket" "guardian_target" {
  bucket = "ai-guardian-test-bucket-${random_id.bucket_id.hex}"
}

resource "aws_s3_bucket" "trail_logs" {
  bucket        = "ai-guardian-logs-${random_id.bucket_id.hex}"
  force_destroy = true
}

# This policy allows AWS to actually write the logs to the bucket
resource "aws_s3_bucket_policy" "trail_policy" {
  bucket = aws_s3_bucket.trail_logs.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.trail_logs.arn
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.trail_logs.arn}/AWSLogs/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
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

resource "aws_cloudwatch_event_rule" "s3_security_event" {
  name        = "detect-s3-misconfig"
  description = "Triggers on S3 Public Access changes"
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

# 1. The IAM Role (The Lambda's identity)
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

# 2. Permissions to write logs and talk to AI (Bedrock)
resource "aws_iam_role_policy_attachment" "lambda_logs" {
  role       = aws_iam_role.lambda_brain_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# 3. Add permission for the Lambda to ask the AI for help
resource "aws_iam_policy" "bedrock_access" {
  name = "BedrockAccess"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action   = "bedrock:InvokeModel"
      Effect   = "Allow"
      Resource = "*"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_bedrock" {
  role       = aws_iam_role.lambda_brain_role.name
  policy_arn = aws_iam_policy.bedrock_access.arn
}

# Zip up the python code
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "lambda_function.py"
  output_path = "lambda_function.zip"
}

# Create the Lambda Function
resource "aws_lambda_function" "ai_brain" {
  filename         = "lambda_function.zip"
  function_name    = "AI_Guardian_Brain"
  role             = aws_iam_role.lambda_brain_role.arn # From the previous step
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.12"
  timeout          = 30 # AI takes a few seconds to 'think'
  
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
}

# Tell EventBridge to send events to this Lambda
resource "aws_cloudwatch_event_target" "lambda_target" {
  rule      = aws_cloudwatch_event_rule.s3_security_event.name
  target_id = "SendToAI"
  arn       = aws_lambda_function.ai_brain.arn
}

# Give EventBridge permission to 'call' the Lambda
resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ai_brain.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.s3_security_event.arn
}

resource "aws_iam_policy" "lambda_s3_heal" {
  name        = "LambdaS3HealPolicy"
  description = "Allows Lambda to restore public access blocks"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutBucketPublicAccessBlock",  # Note the 'Bucket' in the name
          "s3:GetBucketPublicAccessBlock"
        ]
        # Resource must be the BUCKET itself
        Resource = [
          aws_s3_bucket.guardian_target.arn
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "attach_heal" {
  role       = aws_iam_role.lambda_brain_role.name
  policy_arn = aws_iam_policy.lambda_s3_heal.arn
}