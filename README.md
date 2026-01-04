# terraform-aws-infra

## Setup

For each account, allow the usage of Spot instances (refer to [Service-linked role for Spot Instance requests](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/service-linked-roles-spot-instance-requests.html) for details):

```bash
aws iam create-service-linked-role --aws-service-name spot.amazonaws.com
```
