@parameter(path="CreditCard/{creditcardid}/IssuedDevice/Initiate", method="POST", tag="BIAN CreditCard")
@payload(request = "Card.accountId=path.creditcardid, CardAccount.accountId=path.creditcardid, Card.holderName=body.IssuedDeviceAdministrationReference.DeviceName.Name, CardIssue.bin=body.IssuedDeviceAdministrationReference.DeviceVersion, CardIssue.cardSerial=body.IssuedDeviceAdministrationReference.DeviceElement, CardIssue.issuedOn=body.DeviceValidfromDate.DateTimeContent, CardAccount.expiresOn=body.DeviceValidtoDate.DateTimeContent",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidfromDate.DateTimeContent=Card.issuedOn, DeviceValidtoDate.DateTimeContent=Card.expiresOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ issueCard; }

@parameter(path="CreditCard/{creditcardid}/IssuedDevice/{issueddeviceid}/Retrieve", method="GET", tag="BIAN CreditCard")
@payload(request = "Card.accountId=path.creditcardid, Card.cardNumber=path.issueddeviceid",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidfromDate.DateTimeContent=Card.issuedOn, DeviceValidtoDate.DateTimeContent=Card.expiresOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ viewCard; }

@parameter(path="CreditCard/{creditcardid}/IssuedDevice/{issueddeviceid}/Update", method="PUT", tag="BIAN CreditCard")
@payload(request = "Card.accountId=path.creditcardid, Card.cardNumber=path.issueddeviceid, HolderCorrection.holderName=body.IssuedDeviceAdministrationReference.DeviceName.Name, HolderCorrection.expiresOn=body.DeviceValidtoDate.DateTimeContent",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidtoDate.DateTimeContent=Card.expiresOn")
{ correctCard; }

@parameter(path="CreditCard/{creditcardid}/IssuedDevice/{issueddeviceid}/Exchange", method="PUT", tag="BIAN CreditCard")
@payload(request = "CardReplacement.oldCardNumber=path.issueddeviceid, Card.accountId=path.creditcardid, CardAccount.accountId=path.creditcardid, Card.holderName=body.IssuedDeviceAdministrationReference.DeviceName.Name, CardIssue.bin=body.IssuedDeviceAdministrationReference.DeviceVersion, CardIssue.cardSerial=body.IssuedDeviceAdministrationReference.DeviceElement, CardIssue.issuedOn=body.DeviceValidfromDate.DateTimeContent, CardAccount.expiresOn=body.DeviceValidtoDate.DateTimeContent",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidfromDate.DateTimeContent=Card.issuedOn, DeviceValidtoDate.DateTimeContent=Card.expiresOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ replaceCard; }

@parameter(path="CreditCard/{creditcardid}/IssuedDevice/{issueddeviceid}/Request", method="PUT", tag="BIAN CreditCard")
@payload(request = "Card.accountId=path.creditcardid, Card.cardNumber=path.issueddeviceid, Activation.activatedOn=body.DeviceValidfromDate.DateTimeContent",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, DeviceIssueDate.DateTimeContent=Card.issuedOn, DeviceValidfromDate.DateTimeContent=Card.activatedOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ activateCard; }
// BIAN 14.0 IssuedDeviceTracking/Capture InternalNotification: the card status report. The path ids are the
// tracked card number and the notification reference (the notification id is accepted and not stored).
// StatusUpdateDetails carries the reported card status (BLOCKED, LOST, STOLEN or REPLACED).
@parameter(path="IssuedDeviceTracking/{issueddevicetrackingid}/InternalNotification/{internalnotificationid}/Capture", method="PUT", tag="BIAN IssuedDeviceTracking")
@payload(request = "Card.cardNumber=path.issueddevicetrackingid, Card.replacesCard=path.internalnotificationid, CardStatusReport.target=body.StatusUpdateDetails",
         response = "IssuedDeviceReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, StatusUpdateResult=Card.status, StatusUpdateDetails=CardStatusReport.target")
{ reportCardStatus; }

@parameter(path="IssuedDeviceTracking/{issueddevicetrackingid}/Update", method="PUT", tag="BIAN IssuedDeviceTracking")
@payload(request = "TrackingUpdate.cardNumber=path.issueddevicetrackingid, TrackingUpdate.carrierRef=body.SppProfile.CarrierReference, TrackingUpdate.deliveryStatus=body.IssuedDeviceAllocationStatus.StatusReason, TrackingUpdate.updatedOn=body.IssuedDeviceAllocationStatus.StatusDateTime.DateTimeContent",
         response = "IssuedDeviceAllocationInstanceReference.IdentifierValue=CardDelivery.cardNumber, SppProfile.CarrierReference=CardDelivery.carrierRef, IssuedDeviceAllocationStatus.StatusReason=CardDelivery.deliveryStatus, IssuedDeviceAllocationStatus.StatusDateTime.DateTimeContent=CardDelivery.updatedOn, SppProfile.DispatchedOn=CardDelivery.dispatchedOn")
{ updateCardTracking; }

@parameter(path="IssuedDeviceTracking/{issueddevicetrackingid}/Control", method="PUT", tag="BIAN IssuedDeviceTracking")
@payload(request = "ReturnReport.cardNumber=path.issueddevicetrackingid, ReturnReport.returnedOn=body.IssuedDeviceAllocationStatus.StatusDateTime.DateTimeContent",
         response = "IssuedDeviceAllocationInstanceReference.IdentifierValue=CardDelivery.cardNumber, SppProfile.CarrierReference=CardDelivery.carrierRef, IssuedDeviceAllocationStatus.StatusReason=CardDelivery.deliveryStatus, IssuedDeviceAllocationStatus.StatusDateTime.DateTimeContent=CardDelivery.updatedOn, SppProfile.DispatchedOn=CardDelivery.dispatchedOn")
{ returnCardToIssuer; }

@rejectionStatus(CARD_NOT_REPORTABLE="400", STATUS_CHANGE_NOT_ALLOWED="409", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="IssuedDeviceAdministration/Initiate", method="POST", tag="BIAN IssuedDeviceAdministration")
@payload(request = "Card.accountId=body.SppProfile.AccountReference, CardAccount.accountId=body.SppProfile.AccountReference, Card.holderName=body.IssuedDeviceAdministrationReference.DeviceName.Name, CardIssue.bin=body.IssuedDeviceAdministrationReference.DeviceVersion, CardIssue.cardSerial=body.IssuedDeviceAdministrationReference.DeviceElement, CardIssue.issuedOn=body.DeviceValidfromDate.DateTimeContent, CardAccount.expiresOn=body.DeviceValidtoDate.DateTimeContent",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidfromDate.DateTimeContent=Card.issuedOn, DeviceValidtoDate.DateTimeContent=Card.expiresOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ issueCard; }

@parameter(path="IssuedDeviceAdministration/{issueddeviceadministrationid}/Update", method="PUT", tag="BIAN IssuedDeviceAdministration")
@payload(request = "Card.accountId=body.SppProfile.AccountReference, Card.cardNumber=path.issueddeviceadministrationid, HolderCorrection.holderName=body.IssuedDeviceAdministrationReference.DeviceName.Name, HolderCorrection.expiresOn=body.DeviceValidtoDate.DateTimeContent",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidtoDate.DateTimeContent=Card.expiresOn")
{ correctCard; }

@parameter(path="IssuedDeviceAdministration/{issueddeviceadministrationid}/Control", method="PUT", tag="BIAN IssuedDeviceAdministration")
@payload(request = "Card.accountId=body.SppProfile.AccountReference, Card.cardNumber=path.issueddeviceadministrationid, Activation.activatedOn=body.DeviceValidfromDate.DateTimeContent",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, DeviceIssueDate.DateTimeContent=Card.issuedOn, DeviceValidfromDate.DateTimeContent=Card.activatedOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ activateCard; }

@parameter(path="IssuedDeviceAdministration/{issueddeviceadministrationid}/Exchange", method="PUT", tag="BIAN IssuedDeviceAdministration")
@payload(request = "CardReplacement.oldCardNumber=path.issueddeviceadministrationid, Card.accountId=body.SppProfile.AccountReference, CardAccount.accountId=body.SppProfile.AccountReference, Card.holderName=body.IssuedDeviceAdministrationReference.DeviceName.Name, CardIssue.bin=body.IssuedDeviceAdministrationReference.DeviceVersion, CardIssue.cardSerial=body.IssuedDeviceAdministrationReference.DeviceElement, CardIssue.issuedOn=body.DeviceValidfromDate.DateTimeContent, CardAccount.expiresOn=body.DeviceValidtoDate.DateTimeContent",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidfromDate.DateTimeContent=Card.issuedOn, DeviceValidtoDate.DateTimeContent=Card.expiresOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ replaceCard; }

@parameter(path="IssuedDeviceAdministration/{issueddeviceadministrationid}/Retrieve", method="GET", tag="BIAN IssuedDeviceAdministration")
@payload(request = "Card.cardNumber=path.issueddeviceadministrationid",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidfromDate.DateTimeContent=Card.issuedOn, DeviceValidtoDate.DateTimeContent=Card.expiresOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ viewCard; }

@parameter(path="IssuedDeviceAdministration/{issueddeviceadministrationid}/DeviceAssignment/{deviceassignmentid}/Retrieve", method="GET", tag="BIAN IssuedDeviceAdministration")
@payload(request = "Card.cardNumber=path.issueddeviceadministrationid, Card.cardNumber=path.deviceassignmentid",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidfromDate.DateTimeContent=Card.issuedOn, DeviceValidtoDate.DateTimeContent=Card.expiresOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ viewCard; }

@parameter(path="IssuedDeviceAdministration/{issueddeviceadministrationid}/DeviceAssignment/{deviceassignmentid}/Update", method="PUT", tag="BIAN IssuedDeviceAdministration")
@payload(request = "Card.accountId=body.SppProfile.AccountReference, Card.cardNumber=path.issueddeviceadministrationid, HolderCorrection.holderName=body.IssuedDeviceAdministrationReference.DeviceName.Name, HolderCorrection.expiresOn=body.DeviceValidtoDate.DateTimeContent, Card.cardNumber=path.deviceassignmentid",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidtoDate.DateTimeContent=Card.expiresOn")
{ correctCard; }

@parameter(path="IssuedDeviceAdministration/{issueddeviceadministrationid}/DeviceAssignment/{deviceassignmentid}/Control", method="PUT", tag="BIAN IssuedDeviceAdministration")
@payload(request = "Card.accountId=body.SppProfile.AccountReference, Card.cardNumber=path.issueddeviceadministrationid, Activation.activatedOn=body.DeviceValidfromDate.DateTimeContent, Card.cardNumber=path.deviceassignmentid",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, DeviceIssueDate.DateTimeContent=Card.issuedOn, DeviceValidfromDate.DateTimeContent=Card.activatedOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ activateCard; }

@parameter(path="IssuedDeviceAdministration/{issueddeviceadministrationid}/DeviceAssignment/{deviceassignmentid}/Capture", method="PUT", tag="BIAN IssuedDeviceAdministration")
@payload(request = "Card.accountId=path.issueddeviceadministrationid, CardAccount.accountId=path.issueddeviceadministrationid, Card.holderName=body.IssuedDeviceAdministrationReference.DeviceName.Name, CardIssue.bin=body.IssuedDeviceAdministrationReference.DeviceVersion, CardIssue.cardSerial=body.IssuedDeviceAdministrationReference.DeviceElement, CardIssue.issuedOn=body.DeviceValidfromDate.DateTimeContent, CardAccount.expiresOn=body.DeviceValidtoDate.DateTimeContent, Card.accountId=path.deviceassignmentid",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidfromDate.DateTimeContent=Card.issuedOn, DeviceValidtoDate.DateTimeContent=Card.expiresOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ issueCard; }

@parameter(path="IssuedDeviceTracking/{issueddevicetrackingid}/InternalNotification/{internalnotificationid}/Retrieve", method="GET", tag="BIAN IssuedDeviceTracking")
@payload(request = "Card.cardNumber=path.issueddevicetrackingid, Card.cardNumber=path.internalnotificationid",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidfromDate.DateTimeContent=Card.issuedOn, DeviceValidtoDate.DateTimeContent=Card.expiresOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ viewCard; }

@parameter(path="IssuedDeviceTracking/Initiate", method="POST", tag="BIAN IssuedDeviceTracking")
@payload(request = "Card.cardNumber=body.SppProfile.CardReference, Card.replacesCard=body.SppProfile.NotificationReference, CardStatusReport.target=body.StatusUpdateDetails",
         response = "IssuedDeviceReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, StatusUpdateResult=Card.status, StatusUpdateDetails=CardStatusReport.target")
{ reportCardStatus; }

@parameter(path="IssuedDeviceTracking/{issueddevicetrackingid}/InternalNotification/{internalnotificationid}/Update", method="PUT", tag="BIAN IssuedDeviceTracking")
@payload(request = "Card.cardNumber=path.issueddevicetrackingid, Card.replacesCard=path.internalnotificationid, CardStatusReport.target=body.StatusUpdateDetails",
         response = "IssuedDeviceReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, StatusUpdateResult=Card.status, StatusUpdateDetails=CardStatusReport.target")
{ reportCardStatus; }

@parameter(path="IssuedDeviceTracking/{issueddevicetrackingid}/Retrieve", method="GET", tag="BIAN IssuedDeviceTracking")
@payload(request = "Card.cardNumber=path.issueddevicetrackingid",
         response = "IssuedDeviceAdministrationReference.DeviceIdentification.DeviceIdentification.IdentifierValue=Card.cardNumber, IssuedDeviceAdministrationReference.DeviceName.Name=Card.holderName, DeviceValidfromDate.DateTimeContent=Card.issuedOn, DeviceValidtoDate.DateTimeContent=Card.expiresOn, AccountIdentifier.AccountIdentification.IdentifierValue=Card.accountId")
{ viewCard; }
