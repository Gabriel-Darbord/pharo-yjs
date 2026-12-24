"
I tell that a document changed, and hold the change as an update for the other copies, in version 2 of the format. See YDocumentUpdated for version 1.
"
Class {
	#name : 'YDocumentUpdatedV2',
	#superclass : 'YDocumentEvent',
	#instVars : [
		'update'
	],
	#category : 'Yjs-Core-Events',
	#package : 'Yjs-Core',
	#tag : 'Events'
}

{ #category : 'accessing' }
YDocumentUpdatedV2 >> update [
	"Answer the bytes for the other copies."

	^ update
]

{ #category : 'accessing' }
YDocumentUpdatedV2 >> update: aByteArray [

	update := aByteArray
]
