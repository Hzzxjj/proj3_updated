# AWS Setup Script for CodeBuild Project with GitHub Webhook
# PowerShell version for Windows

param(
    [string]$StackName = "proj3-codebuild-stack",
    [string]$Region = "us-west-2",
    [string]$GitHubRepo = "https://github.com/Hzzxjj/proj3_updated",
    [string]$GitHubBranch = "main"
)

Write-Host "🚀 Setting up AWS CodeBuild project for proj3_updated..." -ForegroundColor Green

# Check if AWS CLI is configured
try {
    $callerIdentity = aws sts get-caller-identity 2>$null
    if (-not $callerIdentity) {
        Write-Host "❌ AWS CLI is not configured. Please run 'aws configure' first." -ForegroundColor Red
        exit 1
    }
    Write-Host "✅ AWS CLI is configured" -ForegroundColor Green
} catch {
    Write-Host "❌ AWS CLI is not configured. Please run 'aws configure' first." -ForegroundColor Red
    exit 1
}

# Deploy CloudFormation stack
Write-Host "📦 Deploying CloudFormation stack..." -ForegroundColor Yellow
aws cloudformation deploy `
    --template-file codebuild-setup.yaml `
    --stack-name $StackName `
    --parameter-overrides GitHubRepo=$GitHubRepo GitHubBranch=$GitHubBranch `
    --capabilities CAPABILITY_NAMED_IAM `
    --region $Region

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Failed to deploy CloudFormation stack" -ForegroundColor Red
    exit 1
}

# Get stack outputs
Write-Host "📋 Getting stack outputs..." -ForegroundColor Yellow
$projectName = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --region $Region `
    --query 'Stacks[0].Outputs[?OutputKey==`CodeBuildProjectName`].OutputValue' `
    --output text

$ecrUri = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --region $Region `
    --query 'Stacks[0].Outputs[?OutputKey==`ECRRepositoryURI`].OutputValue' `
    --output text

Write-Host "✅ CodeBuild project created: $projectName" -ForegroundColor Green
Write-Host "✅ ECR repository: $ecrUri" -ForegroundColor Green

# Create ECR repository if it doesn't exist
Write-Host "🐳 Setting up ECR repository..." -ForegroundColor Yellow
try {
    aws ecr describe-repositories --repository-names proj3 --region $Region 2>$null
} catch {
    aws ecr create-repository --repository-name proj3 --region $Region
}

# Get webhook URL for GitHub
Write-Host "🔗 Setting up GitHub webhook..." -ForegroundColor Yellow
try {
    $webhookUrl = aws codebuild create-webhook `
        --project-name $projectName `
        --filter-groups '[[{"type":"EVENT","pattern":"PUSH"},{"type":"HEAD_REF","pattern":"^refs/heads/main$","excludeMatchedPattern":false}]]' `
        --region $Region `
        --query 'webhook.payloadUrl' `
        --output text 2>$null

    if ($webhookUrl) {
        Write-Host "🔗 GitHub Webhook URL: $webhookUrl" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "📝 Next steps:" -ForegroundColor Yellow
        Write-Host "1. Go to your GitHub repository: $GitHubRepo" -ForegroundColor White
        Write-Host "2. Go to Settings > Webhooks" -ForegroundColor White
        Write-Host "3. Click 'Add webhook'" -ForegroundColor White
        Write-Host "4. Paste this URL: $webhookUrl" -ForegroundColor White
        Write-Host "5. Set Content type to 'application/json'" -ForegroundColor White
        Write-Host "6. Select 'Just the push event'" -ForegroundColor White
        Write-Host "7. Click 'Add webhook'" -ForegroundColor White
    } else {
        Write-Host "⚠️  Could not create webhook automatically. You may need to create it manually in the AWS Console." -ForegroundColor Yellow
    }
} catch {
    Write-Host "⚠️  Could not create webhook automatically. You may need to create it manually in the AWS Console." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "🎉 Setup complete!" -ForegroundColor Green
Write-Host "📊 Monitor your builds at: https://$Region.console.aws.amazon.com/codebuild/home?region=$Region#/projects/$projectName" -ForegroundColor Cyan
Write-Host "📝 View logs at: https://$Region.console.aws.amazon.com/cloudwatch/home?region=$Region#logsV2:log-groups/log-group/%2Faws%2Fcodebuild%2F$projectName" -ForegroundColor Cyan
