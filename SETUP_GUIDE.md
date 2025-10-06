# AWS CodeBuild Setup Guide for proj3_updated

This guide will help you set up an AWS CodeBuild project with GitHub webhook integration that triggers builds and logs events to CloudWatch every 30 seconds.

## Prerequisites

1. **AWS CLI installed and configured** with your credentials:
   ```bash
   aws configure
   ```
   Use your AWS credentials and set the region to `us-west-2`

2. **GitHub repository**: https://github.com/Hzzxjj/proj3_updated

## Step 1: Deploy AWS Resources

### Option A: Using PowerShell (Windows)
```powershell
.\setup-aws.ps1
```

### Option B: Using Bash (Linux/Mac/WSL)
```bash
chmod +x setup-aws.sh
./setup-aws.sh
```

### Option C: Manual CloudFormation Deployment
```bash
aws cloudformation deploy \
    --template-file codebuild-setup.yaml \
    --stack-name proj3-codebuild-stack \
    --parameter-overrides \
        GitHubRepo=https://github.com/Hzzxjj/proj3_updated \
        GitHubBranch=main \
    --capabilities CAPABILITY_NAMED_IAM \
    --region us-west-2
```

## Step 2: Set Up GitHub Webhook

1. Go to your GitHub repository: https://github.com/Hzzxjj/proj3_updated
2. Click on **Settings** tab
3. Click on **Webhooks** in the left sidebar
4. Click **Add webhook**
5. Fill in the webhook details:
   - **Payload URL**: Use the URL provided by the setup script (or get it from AWS Console)
   - **Content type**: `application/json`
   - **Secret**: Leave empty
   - **Which events**: Select "Just the push event"
   - **Active**: Check the box
6. Click **Add webhook**

## Step 3: Test the Setup

1. **Make a commit to your repository**:
   ```bash
   git add .
   git commit -m "Test CodeBuild integration"
   git push origin main
   ```

2. **Monitor the build**:
   - Go to [AWS CodeBuild Console](https://us-west-2.console.aws.amazon.com/codebuild/home?region=us-west-2#/projects/proj3-build)
   - You should see a new build triggered automatically

3. **Check CloudWatch logs**:
   - Go to [CloudWatch Logs](https://us-west-2.console.aws.amazon.com/cloudwatch/home?region=us-west-2#logsV2:log-groups/log-group/%2Faws%2Fcodebuild%2Fproj3-build)
   - You should see build logs and application logs every 30 seconds

## Step 4: Verify 30-Second Logging

Your application is configured to log every 30 seconds. You can verify this by:

1. **Check application logs** in CloudWatch:
   - Log Group: `/aws/containerinsights/proj3/application`
   - Look for entries with "INFO in app" every 30 seconds

2. **Check build logs**:
   - Log Group: `/aws/codebuild/proj3-build`
   - Should show build progress and completion

## Architecture Overview

```
GitHub Push → Webhook → CodeBuild → ECR → CloudWatch Logs
     ↓
Every 30s: Analytics App → CloudWatch Logs
```

## Troubleshooting

### Common Issues:

1. **Build fails with ECR permission errors**:
   - Ensure the CodeBuild service role has ECR permissions
   - Check that the ECR repository exists

2. **Webhook not triggering builds**:
   - Verify the webhook URL is correct
   - Check GitHub webhook delivery logs
   - Ensure the branch name matches (main)

3. **No logs in CloudWatch**:
   - Check that the application is running
   - Verify log group permissions
   - Ensure the application is configured to log to stdout

### Useful Commands:

```bash
# Check build status
aws codebuild batch-get-builds --ids <build-id> --region us-west-2

# List recent builds
aws codebuild list-builds-for-project --project-name proj3-build --region us-west-2

# Check ECR repository
aws ecr describe-repositories --repository-names proj3 --region us-west-2

# View CloudWatch logs
aws logs describe-log-streams --log-group-name /aws/codebuild/proj3-build --region us-west-2
```

## Monitoring

- **CodeBuild Console**: https://us-west-2.console.aws.amazon.com/codebuild/home?region=us-west-2#/projects/proj3-build
- **CloudWatch Logs**: https://us-west-2.console.aws.amazon.com/cloudwatch/home?region=us-west-2#logsV2:log-groups
- **ECR Console**: https://us-west-2.console.aws.amazon.com/ecr/repositories/private/639850426965/proj3?region=us-west-2

## Next Steps

1. Set up ECS or EKS to deploy your containerized application
2. Configure auto-scaling based on CloudWatch metrics
3. Set up additional monitoring and alerting
4. Implement blue-green deployments

---

**Note**: Your application will automatically log analytics data every 30 seconds to CloudWatch, and builds will be triggered automatically on every push to the main branch.
