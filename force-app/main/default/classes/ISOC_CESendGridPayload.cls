/**
* @File Name : ISOC_CESendGridPayload.cls
* @Description :
* @Author :
* @Last Modified By : Tolu McCary
* @Last Modified On : Sept 30, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | March 6, 2025 |   | Initial Version
**/

public class ISOC_CESendGridPayload {
    
	public List<Personalization> personalizations;
    public EmailParticipant fromAddress;
  	public EmailParticipant reply_to;
    public String subject;
    public List<EmailContent> content;
    public List<EmailAttachment> attachments;
    public MailSettings mailSettings;
    public Map<String, String> custom_args;
    public ASMSettings asm;     
  	public Long sent_at;

  	public class EmailParticipant {
        public String email;
        public String name;
    
    public EmailParticipant(String email, String name) {
      this.email = email;
      this.name = name;
    }
  }

  public class Personalization {
    public List<EmailParticipant> to;
    public Map<String, String> substitutions;
    @JsonProperty('custom_args') 
    public Map<String, String> custom_args;
    public Personalization(String senderName, String recipientName, String emailBatchRecipientId, Map<String, String> substitutions) {
            this.to = new List<EmailParticipant>{ new EmailParticipant(senderName, recipientName ) };
            this.substitutions = substitutions;
            this.custom_args = new Map<String, String>{
                'emailBatchRecipientId' => emailBatchRecipientId
            }; 
        }
  }

  public class EmailContent {
    public String type;
    public String value;
    
    public EmailContent(String type, String value) {
      this.type = type;
      this.value = value;
    }
  }

  public class EmailAttachment {
    public String content;
    public String filename;
    public String type;
    public String disposition;

    public EmailAttachment(String content, String filename, String type, String disposition) {
            this.content = content;
            this.filename = filename;
            this.type = type;
            this.disposition = disposition;
        }
  }

  public class ASMSettings {
    public List<Integer> groups_to_display;
        public Integer group_id;
  }

  public class MailSettings {
    public SandboxMode sandbox_mode;
  }

  public class SandboxMode {
    public Boolean enable;
  }
}