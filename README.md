# 🛡️ AI Guardian: Self-Healing Cloud Security

![AWS](https://img.shields.io/badge/AWS-232F3E?style=for-the-badge&logo=amazon-aws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)
![AI](https://img.shields.io/badge/Amazon_Nova_Micro-FF9900?style=for-the-badge&logo=amazons3&logoColor=white)

An autonomous, event-driven security framework built on AWS. This project leverages **Generative AI (Amazon Bedrock)** to monitor infrastructure changes and auto-remediate S3 security risks in real-time.

## 🚀 The Problem
Standard security alerts are reactive. By the time a human engineer reviews a "Bucket Made Public" notification, data could already be exfiltrated. Organizations need **Autonomous Security** that can think and act in seconds.

## 🚀 Key Features
* **Real-Time Security Healing:** Automatically detects when S3 buckets are made public and restores "Block Public Access" settings within seconds.
* **AI-Driven Analysis:** Uses **Amazon Bedrock (Nova Micro)** to evaluate configuration changes and decide on remediation steps via natural language understanding.
* **Idempotency & Loop Prevention:** Implemented advanced `userAgent` filtering to prevent recursive execution loops (breaking the "Infinite Loop" defect).
* **Infrastructure as Code (IaC):** 100% of the environment is defined and managed via **Terraform**.

## 🏗️ How It Works
1.  **Detection:** AWS CloudTrail captures sensitive API calls (e.g., `PutBucketPublicAccessBlock`).
2.  **Trigger:** EventBridge matches the event pattern and triggers the "AI Brain" (Lambda).
3.  **Analysis:** Lambda sends the event metadata to **Amazon Bedrock**.
4.  **Remediation:** If the AI confirms a risk, Lambda uses **Boto3** to revert the bucket to a private state.
5.  **Notification:** A summary report is published via **Amazon SNS** to the administrator's email.

## 🛠️ Tech Stack
* **Cloud:** AWS (S3, Lambda, EventBridge, CloudTrail, SNS, IAM)
* **AI/ML:** Amazon Bedrock (Nova Micro v1.0)
* **IaC:** Terraform
* **Language:** Python 3.x (Boto3 SDK)

## 🛡️ Advanced Problem Solving: The "Infinite Loop" Fix
A major challenge in event-driven security is the **Feedback Loop**—where the Lambda's fix triggers a new event, causing infinite executions and notification spam.

**My Solution:** I implemented **Context-Aware Idempotency**. The Lambda inspects the `userAgent` of the event. If the string contains `lambda` or `awshc` (indicating the action was performed by the AI itself), the function exits immediately. This ensures zero-waste execution and maintains system stability.

## 📦 Deployment
1.  **Clone the Repo:**
    ```bash
    git clone [https://github.com/your-username/ai-guardian.git](https://github.com/your-username/ai-guardian.git)
    cd ai-guardian
    ```
2.  **Setup Variables:**
    Create a `terraform.tfvars` file and add your alert email:
    ```hcl
    alert_email = "your-email@example.com"
    ```
3.  **Deploy:**
    ```bash
    terraform init
    terraform apply
    ```

## 📊 Sample Incident Report
> **Subject:** 🛡️ AI Guardian: Security Breach Prevented
> 
> **Message:**
> 🚨 AI GUARDIAN ACTION REPORT 🚨
> -------------------------------
> Event: S3 Bucket 'production-data-01' was made PUBLIC.
> AI Analysis: Critical security risk detected.
> Action Taken: Auto-remediated. Public access has been BLOCKED.
> Status: Account Secured ✅

---
*DISCLAIMER: This project is created as part of a Cloud Security & AIOps portfolio project. Purely Educational Purpose*