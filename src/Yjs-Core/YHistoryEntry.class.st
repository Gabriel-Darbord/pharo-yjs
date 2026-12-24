"
I am one change in a YHistory: its time, its origin and the update that it was.

"
Class {
	#name : 'YHistoryEntry',
	#superclass : 'Object',
	#instVars : [
		'time',
		'origin',
		'update'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YHistoryEntry class >> time: aDateAndTime origin: anObject update: aByteArray [

	^ self new setTime: aDateAndTime origin: anObject update: aByteArray
]

{ #category : 'accessing' }
YHistoryEntry >> clients [
	"Answer the numbers of the clients who wrote something in this change. Who only deleted is not known."

	^ (YUpdate fromBytes: update) endClocks clients
]

{ #category : 'accessing' }
YHistoryEntry >> origin [
	"Answer what the code that made the change told about where it comes from."

	^ origin
]

{ #category : 'initialization' }
YHistoryEntry >> setTime: aDateAndTime origin: anObject update: aByteArray [

	time := aDateAndTime.
	origin := anObject.
	update := aByteArray
]

{ #category : 'accessing' }
YHistoryEntry >> time [

	^ time
]

{ #category : 'accessing' }
YHistoryEntry >> update [
	"Answer the change, in version 1 of the format."

	^ update
]
