def lambda_handler(event, context):

    for record in event["Records"]:
        print("File Name:", record["s3"]["object"]["key"])

    return {
        "statusCode": 200
    }
