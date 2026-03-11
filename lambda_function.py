import json
import boto3
import os

def lambda_handler(event, context):
    s3 = boto3.client('s3')
    sns = boto3.client('sns')
    bedrock = boto3.client(service_name='bedrock-runtime', region_name='us-east-1')
    
    TOPIC_ARN = os.environ.get('SNS_TOPIC_ARN')

    if event.get('source') == "aws.s3":
        detail = event.get('detail', {})
        bucket_name = detail.get('requestParameters', {}).get('bucketName', 'Unknown')
        
        # 🛡️ THE ULTIMATE LOOP FIX: Check the User Agent
        # If 'lambda' is in the userAgent, this was the AI's own action. STOP.
        agent = detail.get('userAgent', '').lower()
        if 'lambda' in agent or 'awshc' in agent:
            print(f"Skipping: Action was performed by {agent} (The AI itself).")
            return {"status": "Loop Prevented"}

        # 🛡️ CHECK STATUS: Is it actually public?
        try:
            current = s3.get_public_access_block(Bucket=bucket_name)
            config = current.get('PublicAccessBlockConfiguration', {})
            # If everything is already True, no need to fix it.
            if all(config.values()):
                print("Bucket is already secure. Exit.")
                return {"status": "Already Secure"}
        except Exception:
            print("No public access block found. Proceeding to fix.")

        # --- AI ANALYSIS ---
        prompt = f"The S3 bucket '{bucket_name}' has been made public. Respond with ONLY: 'RESTORE_PRIVATE_ACCESS'"
        
        response = bedrock.invoke_model(
            modelId='amazon.nova-micro-v1:0',
            body=json.dumps({"messages": [{"role": "user", "content": [{"text": prompt}]}]})
        )
        result = json.loads(response.get('body').read())
        ai_decision = result['output']['message']['content'][0]['text']

        if "RESTORE_PRIVATE_ACCESS" in ai_decision:
            s3.put_public_access_block(
                Bucket=bucket_name,
                PublicAccessBlockConfiguration={
                    'BlockPublicAcls': True, 'IgnorePublicAcls': True,
                    'BlockPublicPolicy': True, 'RestrictPublicBuckets': True
                }
            )
            
            sns.publish(
                TopicArn=TOPIC_ARN, 
                Subject="🛡️ AI Guardian: Fixed!", 
                Message=f"Bucket {bucket_name} was made public and has been auto-remediated."
            )
            return {"status": "Healed"}

    return {'statusCode': 200}