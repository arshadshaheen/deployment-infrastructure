#!/usr/bin/env python3
"""
EC2 Spot Instance Termination Handler

Handles EC2 Spot Instance Interruption Warnings by gracefully
draining ECS tasks from the instance before termination.

Triggered by: EventBridge rule matching EC2 Spot Interruption Warnings
"""

import boto3
import json
import os
import logging

# Configure logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Initialize AWS clients
ecs = boto3.client('ecs')
ec2 = boto3.client('ec2')
autoscaling = boto3.client('autoscaling')


def handler(event, context):
    """
    Main Lambda handler function
    
    Args:
        event: EventBridge event containing spot interruption warning
        context: Lambda context
        
    Returns:
        dict: Status code and message
    """
    try:
        logger.info(f"Received event: {json.dumps(event)}")
        
        # Get cluster name from environment
        cluster_name = os.environ.get('CLUSTER_NAME')
        if not cluster_name:
            logger.error("CLUSTER_NAME environment variable not set")
            return {
                'statusCode': 500,
                'body': json.dumps('Configuration error: CLUSTER_NAME not set')
            }
        
        # Extract instance ID from event
        instance_id = event['detail']['instance-id']
        logger.info(f"Processing spot interruption for instance: {instance_id}")
        
        # Find the container instance ARN for this EC2 instance
        container_instance_arn = get_container_instance_arn(cluster_name, instance_id)
        
        if not container_instance_arn:
            logger.warning(f"No container instance found for EC2 instance {instance_id}")
            return {
                'statusCode': 404,
                'body': json.dumps(f'Container instance not found for {instance_id}')
            }
        
        # Set instance to DRAINING state
        drain_container_instance(cluster_name, container_instance_arn, instance_id)
        
        return {
            'statusCode': 200,
            'body': json.dumps(f'Successfully initiated draining for {instance_id}')
        }
        
    except Exception as e:
        logger.error(f"Error processing spot interruption: {str(e)}")
        return {
            'statusCode': 500,
            'body': json.dumps(f'Error: {str(e)}')
        }


def get_container_instance_arn(cluster_name, ec2_instance_id):
    """
    Find the ECS container instance ARN for a given EC2 instance
    
    Args:
        cluster_name: Name of the ECS cluster
        ec2_instance_id: EC2 instance ID
        
    Returns:
        str: Container instance ARN or None if not found
    """
    try:
        # List all container instances in the cluster
        response = ecs.list_container_instances(cluster=cluster_name)
        
        if not response.get('containerInstanceArns'):
            logger.warning(f"No container instances found in cluster {cluster_name}")
            return None
        
        # Describe container instances to find the matching EC2 instance
        describe_response = ecs.describe_container_instances(
            cluster=cluster_name,
            containerInstances=response['containerInstanceArns']
        )
        
        # Find the container instance matching our EC2 instance ID
        for container_instance in describe_response.get('containerInstances', []):
            if container_instance['ec2InstanceId'] == ec2_instance_id:
                logger.info(f"Found container instance: {container_instance['containerInstanceArn']}")
                return container_instance['containerInstanceArn']
        
        logger.warning(f"EC2 instance {ec2_instance_id} not registered as container instance")
        return None
        
    except Exception as e:
        logger.error(f"Error finding container instance: {str(e)}")
        return None


def drain_container_instance(cluster_name, container_instance_arn, instance_id):
    """
    Set container instance to DRAINING status
    
    This causes ECS to:
    1. Stop placing new tasks on this instance
    2. Gracefully stop existing tasks
    3. Move tasks to other instances
    
    Args:
        cluster_name: Name of the ECS cluster
        container_instance_arn: ARN of container instance to drain
        instance_id: EC2 instance ID (for logging)
    """
    try:
        # Update container instance status to DRAINING
        response = ecs.update_container_instances_state(
            cluster=cluster_name,
            containerInstances=[container_instance_arn],
            status='DRAINING'
        )
        
        logger.info(f"Successfully set instance {instance_id} to DRAINING state")
        logger.info(f"Response: {json.dumps(response, default=str)}")
        
        # Log tasks that will be drained
        tasks = ecs.list_tasks(
            cluster=cluster_name,
            containerInstance=container_instance_arn
        )
        
        if tasks.get('taskArns'):
            logger.info(f"Will drain {len(tasks['taskArns'])} tasks from instance {instance_id}")
            logger.info(f"Task ARNs: {tasks['taskArns']}")
        else:
            logger.info(f"No tasks running on instance {instance_id}")
        
    except Exception as e:
        logger.error(f"Error draining container instance: {str(e)}")
        raise


# For local testing
if __name__ == "__main__":
    # Example test event
    test_event = {
        "detail": {
            "instance-id": "i-1234567890abcdef0",
            "instance-action": "terminate"
        }
    }
    
    # Set test environment
    os.environ['CLUSTER_NAME'] = 'test-cluster'
    
    # Run handler
    result = handler(test_event, None)
    print(json.dumps(result, indent=2))

