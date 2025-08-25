#!/bin/bash

# Upload Digi2U AI Swarm to GitHub
# Usage: Replace YOUR_USERNAME with your actual GitHub username, then run this script

echo "🚀 Uploading Digi2U AI Swarm to GitHub..."

# Check if we're in the right directory
if [ ! -f "complete_schema_setup.sql" ]; then
    echo "❌ Error: Not in the correct directory. Please run this from the Synology_Deployment_Blueprint_Digi2U folder"
    exit 1
fi

# Prompt for GitHub username
read -p "Enter your GitHub username: " github_username

if [ -z "$github_username" ]; then
    echo "❌ Error: GitHub username is required"
    exit 1
fi

# Set the repository URL
repo_url="https://github.com/${github_username}/Digi2U-AI-Swarm-Synology-Blueprint.git"

echo "📡 Connecting to: $repo_url"

# Add remote origin
git remote add origin "$repo_url"

# Verify remote was added
echo "✅ Remote added successfully:"
git remote -v

# Push to GitHub
echo "📤 Pushing to GitHub..."
git branch -M main
git push -u origin main

if [ $? -eq 0 ]; then
    echo "🎉 SUCCESS! Your Digi2U AI Swarm is now on GitHub!"
    echo "📍 Repository URL: https://github.com/${github_username}/Digi2U-AI-Swarm-Synology-Blueprint"
    echo ""
    echo "✅ Uploaded files:"
    echo "  - Complete database schema (10 AI agents)"
    echo "  - n8n automation workflows"
    echo "  - Docker Compose configurations"
    echo "  - Comprehensive documentation"
    echo "  - Launch instructions"
    echo ""
    echo "🚀 Ready to deploy on any Synology NAS!"
else
    echo "❌ Upload failed. Common issues:"
    echo "  1. Repository doesn't exist on GitHub yet"
    echo "  2. Authentication required (use personal access token)"
    echo "  3. Network connectivity issues"
    echo ""
    echo "💡 Create the repository on GitHub first, then re-run this script"
fi