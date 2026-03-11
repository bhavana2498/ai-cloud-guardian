import json
import boto3
import re

def lambda_handler(event, context):
    s3 = boto3.client('s3')
    bedrock = boto3.client(service_name='bedrock-runtime', region_name='us-east-1')
    
    # 1. Parse Event
    detail = event.get('detail', {})
    bucket_name = detail.get('requestParameters', {}).get('bucketName')
    
    # 2. Ask AI for the fix (Structured Response)
    prompt = f"""
    Human: The S3 bucket '{bucket_name}' has had its Public Access Block removed. 
    This is a critical security risk. 
    Provide ONLY a JSON response in this format: 
    {{"risk_level": "CRITICAL", "action": "RESTORE_PRIVATE_ACCESS"}}
    Assistant:"""

    response = bedrock.invoke_model(
        modelId='amazon.nova-micro-v1:0',
        body=json.dumps({
            "messages": [{"role": "user", "content": [{"text": prompt}]}]
        })
    )
    
    result = json.loads(response.get('body').read())
    ai_decision = result['output']['message']['content'][0]['text']
    
    # 3. Auto-Heal (The Remediation)
    if "RESTORE_PRIVATE_ACCESS" in ai_decision:
        print(f"🛡️ AI Decision: Remediation Required. Healing bucket: {bucket_name}")
        
        s3.put_public_access_block(
            Bucket=bucket_name,
            PublicAccessBlockConfiguration={
                'BlockPublicAcls': True,
                'IgnorePublicAcls': True,
                'BlockPublicPolicy': True,
                'RestrictPublicBuckets': True
            }
        )
        print(f"✅ Success: Public access has been blocked for {bucket_name}")
    
    return {'statusCode': 200, 'body': 'Bucket Healed'}