WITH baseline AS
    (
        SELECT
            if(actorEmail != '', actorEmail, actorID) AS baselineActor,
            groupUniqArray(srcASOrganization) AS knownASOrgs
        FROM cf_audit_v2_logs
        WHERE (receivedAt >= ({to:DateTime} - toIntervalMonth(1))) AND (receivedAt < {from:DateTime}) AND (actorContext IN ('api', 'api_key', 'api_token')) AND (srcASOrganization != '')
        GROUP BY baselineActor
    )
SELECT
    recent.apiActor AS apiActor,
    recent.srcASOrganization AS srcASOrganization,
    empty(baseline.baselineActor) AS newActor,
    recent.srcIPs AS srcIPs,
    recent.actorContexts AS actorContexts,
    recent.actions AS actions,
    recent.accountName AS accountName,
    recent.eventCount AS eventCount,
    recent.firstSeen AS firstSeen,
    recent.lastSeen AS lastSeen
FROM
(
    SELECT
        if(actorEmail != '', actorEmail, actorID) AS apiActor,
        srcASOrganization,
        groupUniqArray(srcIP) AS srcIPs,
        groupUniqArray(actorContext) AS actorContexts,
        groupUniqArray(actionDescription) AS actions,
        any(accountName) AS accountName,
        count() AS eventCount,
        min(eventTime) AS firstSeen,
        max(eventTime) AS lastSeen
    FROM cf_audit_v2_logs
    WHERE (receivedAt >= {from:DateTime}) AND (receivedAt < {to:DateTime}) AND (actorContext IN ('api', 'api_key', 'api_token')) AND (srcASOrganization != '')
    GROUP BY
        apiActor,
        srcASOrganization
) AS recent
LEFT JOIN baseline ON recent.apiActor = baseline.baselineActor
WHERE NOT has(baseline.knownASOrgs, recent.srcASOrganization)
