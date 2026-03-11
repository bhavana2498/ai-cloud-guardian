# 🛡️ AI Cloud Guardian: Autonomous S3 Security with Amazon Nova

![AWS](https://img.shields.io/badge/AWS-232F3E?style=for-the-badge&logo=amazon-aws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)
![AI](https://img.shields.io/badge/Amazon_Nova_Micro-FF9900?style=for-the-badge&logo=amazons3&logoColor=white)

An event-driven, "Self-Healing" cloud security system that uses **Amazon Nova Micro** to detect, analyze, and automatically remediate S3 bucket misconfigurations in real-time.

## 🚀 Why Amazon Nova Micro?
For this project, I chose **Amazon Nova Micro** over larger models like Claude 3.5. 
* **Latency:** Security remediation requires near-instant response. Nova Micro provides the lowest latency for text-based analysis.
* **Cost Efficiency:** Running a security guardian 24/7 requires a model with a high price-performance ratio. 
* **Precision:** Nova Micro excels at following structured instructions (like returning specific remediation codes).

## 🏗️ Architecture
1. **Event Ingestion:** AWS CloudTrail logs a `DeletePublicAccessBlock` event.
2. **Filtering:** EventBridge matches the pattern and triggers the Lambda "Brain."
3. **Inference:** The Lambda function prompts **Amazon Nova Micro** to analyze the event metadata.
4. **Remediation:** If the AI identifies a risk, it executes a `put_public_access_block` command via Boto3 to restore privacy.

## 🛠️ Tech Stack
* **Cloud:** AWS (S3, CloudTrail, EventBridge, Lambda)
* **AI Engine:** Amazon Bedrock (Model: `amazon.nova-micro-v1:0`)
* **Infrastructure:** Terraform (IaC)
* **Language:** Python 3.12

## 🚦 Results
* **MTTR (Mean Time to Remediation):** < 60 seconds.
* **Cost per Remediation:** < $0.001.

---
*DISCLAIMER: This project is created as part of a Cloud Security & AIOps portfolio project. Purely Educational Purpose*