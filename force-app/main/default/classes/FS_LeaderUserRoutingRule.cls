global without sharing class FS_LeaderUserRoutingRule extends Framework.Domain {

    private final FS_LeaderUserService leaderUserService;

    public FS_LeaderUserRoutingRule(List<FS_Position__c> sObjectList) {
        super(sObjectList);
        this.leaderUserService = new FS_LeaderUserService();
    }

    global class Constructor implements Framework.Domain.DomainConstructor  {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_LeaderUserRoutingRule(sObjectList);
        }
    }

    global override void afterInsert() {
        for (SObject sObj : this.records) {
            FS_Position__c position = (FS_Position__c) sObj;

            this.leaderUserService.register(position, null);
        }

        try {
            this.process();
        } catch (Exception e) {
            System.debug(e.getLineNumber());
            System.debug(e.getMessage());
        }
    }

    global override void afterUpdate(Map<Id, SObject> existingRecords) {
        for (SObject sObj : this.records) {
            FS_Position__c position = (FS_Position__c) sObj;
            FS_Position__c oldPosition = (FS_Position__c) existingRecords.get(sObj.Id);

            this.leaderUserService.register(position, oldPosition);
        }

        try {
            this.process();
        } catch (Exception e) {
            System.debug(e.getLineNumber());
            System.debug(e.getMessage());
        }
    }

    private void process() {
        try {
            this.leaderUserService.prepare();
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
        }
    }
}