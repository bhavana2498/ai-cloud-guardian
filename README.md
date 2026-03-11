# 🛡️ AI Cloud Guardian: Autonomous S3 Security with Amazon Nova

![AWS](https://img.shields.io/badge/AWS-232F3E?style=for-the-badge&logo=amazon-aws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)
![AI](https://img.shields.io/badge/Amazon_Nova_Micro-FF9900?style=for-the-badge&logo=amazons3&logoColor=white)

An event-driven, "Self-Healing" cloud security system that uses **Amazon Nova Micro** to detect, analyze, and automatically remediate S3 bucket misconfigurations in real-time.

## 🚀 The Problem
Standard security alerts are reactive. By the time a human engineer reviews a "Bucket Made Public" notification, data could already be exfiltrated. Organizations need **Autonomous Security** that can think and act in seconds.

## ✨ Key Features
* **Real-Time Detection:** Monitors AWS API calls via CloudTrail and EventBridge.
* **AI Logic (Bedrock):** Uses the `Nova Micro` model to evaluate the risk and determine the exact fix.
* **Auto-Remediation:** Automatically restores "Block Public Access" settings if a breach is detected.
* **Infrastructure as Code:** Fully deployable via Terraform.

## 🏗️ Architecture

1. **Detection:** A user accidentally (or maliciously) disables "Block Public Access" on an S3 bucket.
2. **Orchestration:** EventBridge catches the specific API call and triggers a Lambda function.
3. **Inference:** Lambda sends the event metadata to **Amazon Bedrock**.
4. **Action:** The AI confirms the risk, and Lambda executes a `Boto3` command to "Heal" the bucket.

## 🛠️ Tech Stack
* **Cloud:** AWS (S3, CloudTrail, EventBridge, Lambda)
* **AI:** Amazon Bedrock (Nova Micro model)
* **IaC:** Terraform
* **Language:** Python 3.12 (Boto3)

## 🚦 Getting Started

### Prerequisites
* AWS Account with Bedrock model access enabled.
* Terraform installed.
* AWS CLI configured.

### Deployment
1. Clone the repository.
2. Run `terraform init`.
3. Run `terraform apply`.

## 📈 Results (Proof of Concept)
In testing, the "Mean Time to Remediation" (MTTR) was reduced from minutes (human response) to **under 60 seconds** (automated response).

---
*DISCLAIMER: This project is created as part of a Cloud Security & AIOps portfolio project. Purely Educational Purpose*