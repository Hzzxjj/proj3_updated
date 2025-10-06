#!/bin/bash

# AWS Setup Script for CodeBuild Project with GitHub Webhook
# Make sure you have AWS CLI configured with your credentials

set -e

echo "🚀 Setting up AWS CodeBuild project for proj3_updated..."

# Variables
STACK_NAME="proj3-codebuild-stack"
REGION="us-west-2"
GITHUB_REPO="https://github.com/Hzzxjj/proj3_updated"
GITHUB_BRANCH="main"

# Check if AWS CLI is configured
if ! aws sts get-caller-identity > /dev/null 2>&1; then
    echo "❌ AWS CLI is not configured. Please run 'aws configure' first."
    exit 1
fi

echo "✅ AWS CLI is configured"

# Deploy CloudFormation stack
echo "📦 Deploying CloudFormation stack..."
aws cloudformation deploy \
    --template-file codebuild-setup.yaml \
    --stack-name $STACK_NAME \
    --parameter-overrides \
        GitHubRepo=$GITHUB_REPO \
        GitHubBranch=$GITHUB_BRANCH \
    --capabilities CAPABILITY_NAMED_IAM \
    --region $REGION

# Get stack outputs
echo "📋 Getting stack outputs..."
PROJECT_NAME=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[?OutputKey==`CodeBuildProjectName`].OutputValue' \
    --output text)

ECR_URI=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[?OutputKey==`ECRRepositoryURI`].OutputValue' \
    --output text)

echo "✅ CodeBuild project created: $PROJECT_NAME"
echo "✅ ECR repository: $ECR_URI"

# Create ECR repository if it doesn't exist
echo "🐳 Setting up ECR repository..."
aws ecr describe-repositories --repository-names proj3 --region $REGION > /dev/null 2>&1 || \
aws ecr create-repository --repository-name proj3 --region $REGION

# Get webhook URL for GitHub
WEBHOOK_URL=$(aws codebuild create-webhook \
    --project-name $PROJECT_NAME \
    --filter-groups '[[{"type":"EVENT","pattern":"PUSH"},{"type":"HEAD_REF","pattern":"^refs/heads/main$","excludeMatchedPattern":false}]]' \
    --region $REGION \
    --query 'webhook.payloadUrl' \
    --output text 2>/dev/null || echo "")

if [ -n "$WEBHOOK_URL" ]; then
    echo "🔗 GitHub Webhook URL: $WEBHOOK_URL"
    echo ""
    echo "📝 Next steps:"
    echo "1. Go to your GitHub repository: $GITHUB_REPO"
    echo "2. Go to Settings > Webhooks"
    echo "3. Click 'Add webhook'"
    echo "4. Paste this URL: $WEBHOOK_URL"
    echo "5. Set Content type to 'application/json'"
    echo "6. Select 'Just the push event'"
    echo "7. Click 'Add webhook'"
else
    echo "⚠️  Could not create webhook automatically. You may need to create it manually in the AWS Console."
fi

echo ""
echo "🎉 Setup complete!"
echo "📊 Monitor your builds at: https://$REGION.console.aws.amazon.com/codebuild/home?region=$REGION#/projects/$PROJECT_NAME"
echo "📝 View logs at: https://$REGION.console.aws.amazon.com/cloudwatch/home?region=$REGION#logsV2:log-groups/log-group/%2Faws%2Fcodebuild%2F$PROJECT_NAME"
