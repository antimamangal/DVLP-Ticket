@SuppressWarnings('PMD.ApexDoc')

global without sharing class FS_LeaderValidationRoutingRule extends Framework.Domain {

    private final FS_LeaderValidationService leaderValidationService;

    public FS_LeaderValidationRoutingRule(List<FS_Position__c> sObjectList) {
        super(sObjectList);

        this.leaderValidationService = new FS_LeaderValidationService();
    }

    global class Constructor implements Framework.Domain.DomainConstructor  {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_LeaderValidationRoutingRule(sObjectList);
        }
    }

    global override void afterInsert() {
        for (SObject sObj : this.records) {
            FS_Position__c position = (FS_Position__c) sObj;

            this.leaderValidationService.registerPosition(position, null);
        }

        this.leaderValidationService.process();
    }

    global override void afterUpdate(Map<Id, SObject> existingRecords) {
        for (SObject sObj : this.records) {
            FS_Position__c position = (FS_Position__c) sObj;
            FS_Position__c oldPosition = (FS_Position__c) existingRecords.get(sObj.Id);

            this.leaderValidationService.registerPosition(position, oldPosition);
        }

        this.leaderValidationService.process();
    }
}