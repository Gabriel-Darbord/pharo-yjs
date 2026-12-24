"
I tell that a document changed, and hold the change as an update for the other copies, in version 1 of the format.
"
Class {
	#name : 'YDocumentUpdated',
	#superclass : 'YDocumentEvent',
	#instVars : [
		'update'
	],
	#category : 'Yjs-Core-Events',
	#package : 'Yjs-Core',
	#tag : 'Events'
}

{ #category : 'accessing' }
YDocumentUpdated >> update [
	"Answer the bytes for the other copies."

	^ update
]

{ #category : 'accessing' }
YDocumentUpdated >> update: aByteArray [

	update := aByteArray
]
