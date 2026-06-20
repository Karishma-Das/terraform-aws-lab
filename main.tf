provider "aws" {
  region = "ap-south-1"
}

data "aws_ami" "amazon_linux" {
  most_recent = true

  owners = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*"]
  }
}

resource "aws_instance" "lab" {

  ami           = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"

  associate_public_ip_address = false

  tags = {
    Name = "terraform-lab"
  }
}

resource "aws_sqs_queue" "lab_queue" {
  name = "lab-queue"
}

resource "aws_s3_bucket" "bucket" {
  bucket = "karishma-das-lab-2026-987654"
}

resource "aws_iam_role" "lambda_role" {

  name = "lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"

      Principal = {
        Service = "lambda.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "basic" {

  role       = aws_iam_role.lambda_role.name

  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_lambda_function" "lab_lambda" {

  filename         = "lambda/lambda.zip"
  function_name    = "lab-lambda"
  role             = aws_iam_role.lambda_role.arn
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.12"
  source_code_hash = filebase64sha256("lambda/lambda.zip")
}

resource "aws_lambda_permission" "allow_bucket" {

  statement_id = "AllowExecutionFromS3"

  action = "lambda:InvokeFunction"

  function_name = aws_lambda_function.lab_lambda.function_name

  principal = "s3.amazonaws.com"

  source_arn = aws_s3_bucket.bucket.arn
}

resource "aws_s3_bucket_notification" "bucket_notification" {

  bucket = aws_s3_bucket.bucket.id

  lambda_function {

    lambda_function_arn = aws_lambda_function.lab_lambda.arn

    events = [
      "s3:ObjectCreated:*"
    ]
  }

  depends_on = [
    aws_lambda_permission.allow_bucket
  ]
}
