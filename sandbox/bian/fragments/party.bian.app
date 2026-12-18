@parameter(path="PartyReferenceDataDirectory/Register", method="POST", tag="BIAN PartyReferenceDataDirectory")
@payload(request = "PartyRegistration.partyId=body.PartyReference.PartyIdentification.PartyIdentification.IdentifierValue, PartyRegistration.kind=body.PartyType, PartyRegistration.contactRef=body.PartyReference.PartyName.Name",
         response = "PartyReference.PartyIdentification.PartyIdentification.IdentifierValue=PartyReference.partyId, PartyReference.PartyName.Name=PartyReference.contactRef")
{ registerParty; }

@parameter(path="PartyReferenceDataDirectory/{partyreferencedatadirectoryid}/Retrieve", method="GET", tag="BIAN PartyReferenceDataDirectory")
@payload(request = "PartySelection.partyId=path.partyreferencedatadirectoryid",
         response = "PartyReference.PartyIdentification.PartyIdentification.IdentifierValue=PartyReference.partyId, PartyReference.PartyName.Name=PartyReference.contactRef")
{ viewParty; }

@parameter(path="PartyReferenceDataDirectory/{partyreferencedatadirectoryid}/Update", method="PUT", tag="BIAN PartyReferenceDataDirectory")
@payload(request = "PartyContactChange.partyId=path.partyreferencedatadirectoryid, PartyContactChange.contactRef=body.PartyReference.PartyName.Name",
         response = "PartyReference.PartyIdentification.PartyIdentification.IdentifierValue=PartyReference.partyId, PartyReference.PartyName.Name=PartyReference.contactRef")
{ changePartyContact; }

@parameter(path="PartyReferenceDataDirectory/{partyreferencedatadirectoryid}/Control", method="PUT", tag="BIAN PartyReferenceDataDirectory")
@payload(request = "PartyRestrictionOrder.partyId=path.partyreferencedatadirectoryid, PartyRestrictionOrder.reason=body.SppProfile.RestrictionReason, PartyRestrictionOrder.restrictedOn=body.DirectoryEntryDate.DateContent",
         response = "PartyReference.PartyIdentification.PartyIdentification.IdentifierValue=PartyRestriction.partyId, DirectoryEntryDate.DateContent=PartyRestriction.restrictedOn, SppProfile.RestrictionReason=PartyRestriction.reason")
{ restrictParty; }

@rejectionStatus(PARTY_EXISTS="409", PARTY_ID_REQUIRED="400", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="PartyReferenceDataDirectory/{partyreferencedatadirectoryid}/Reference/{referenceid}/Update", method="PUT", tag="BIAN PartyReferenceDataDirectory")
@payload(request = "PartyContactChange.partyId=path.partyreferencedatadirectoryid, PartyContactChange.contactRef=body.PartyReference.PartyName.Name, PartyContactChange.partyId=path.referenceid",
         response = "PartyReference.PartyIdentification.PartyIdentification.IdentifierValue=PartyReference.partyId, PartyReference.PartyName.Name=PartyReference.contactRef")
{ changePartyContact; }

@parameter(path="PartyReferenceDataDirectory/{partyreferencedatadirectoryid}/Reference/{referenceid}/Retrieve", method="GET", tag="BIAN PartyReferenceDataDirectory")
@payload(request = "PartySelection.partyId=path.partyreferencedatadirectoryid, PartySelection.partyId=path.referenceid",
         response = "PartyReference.PartyIdentification.PartyIdentification.IdentifierValue=PartyReference.partyId, PartyReference.PartyName.Name=PartyReference.contactRef")
{ viewParty; }

@parameter(path="PartyReferenceDataDirectory/{partyreferencedatadirectoryid}/Request", method="PUT", tag="BIAN PartyReferenceDataDirectory")
@payload(request = "PartyRestrictionLift.partyId=path.partyreferencedatadirectoryid, PartyRestrictionLift.liftedOn=body.DirectoryEntryDate.DateContent",
         response = "PartyReference.PartyIdentification.PartyIdentification.IdentifierValue=PartyRestrictionLift.partyId, DirectoryEntryDate.DateContent=PartyRestrictionLift.liftedOn")
{ liftPartyRestriction; }
