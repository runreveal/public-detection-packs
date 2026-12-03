WITH created_users AS (
    SELECT
        JSONExtractString(rawLog, 'recipientAccountId') AS accountId,
        JSONExtractString(requestParameters, 'userName') AS userName,
        eventTime AS userCreatedAt,
        `userIdentity.arn` AS userCreatedBy
    FROM aws_cloudtrail_logs
    WHERE (receivedAt > ({from:DateTime} - toIntervalMinute({window:UInt32})))
        AND (receivedAt < {to:DateTime})
        AND eventSource = 'iam.amazonaws.com'
        AND eventName = 'CreateUser'
        AND errorCode = ''
)
SELECT
    login_profile.*,
    created_users.userCreatedAt,
    created_users.userCreatedBy
FROM aws_cloudtrail_logs AS login_profile
INNER JOIN created_users
    ON created_users.accountId = JSONExtractString(login_profile.rawLog, 'recipientAccountId')
    AND created_users.userName = JSONExtractString(login_profile.requestParameters, 'userName')
WHERE (login_profile.receivedAt > {from:DateTime})
    AND (login_profile.receivedAt < {to:DateTime})
    AND login_profile.eventSource = 'iam.amazonaws.com'
    AND login_profile.eventName = 'CreateLoginProfile'
    AND login_profile.errorCode = ''
    AND login_profile.eventTime >= created_users.userCreatedAt
    AND login_profile.eventTime <= created_users.userCreatedAt + toIntervalMinute({window:UInt32})
