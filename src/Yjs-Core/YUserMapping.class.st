"
I am the part of a YPermanentUserData that writes: under my `label` the deletions of this copy are recorded, when my `filter` agrees.

`record` is the YUserRecord that I write into. `client` is there when I follow the number of the document, which can change. `missed` holds what was deleted while the document had no record for my label. It is written when there is one again. YPermanentUserData makes me.

Reference: `PermanentUserData.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).

"
Class {
	#name : 'YUserMapping',
	#superclass : 'Object',
	#instVars : [
		'label',
		'client',
		'filter',
		'record',
		'missed'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'testing' }
YUserMapping >> accepts: aTransaction [

	^ filter cull: aTransaction cull: aTransaction deleteSet
]

{ #category : 'accessing' }
YUserMapping >> client [
	"Answer the number of the document when I follow it, or nil."

	^ client
]

{ #category : 'accessing' }
YUserMapping >> client: anInteger [

	client := anInteger
]

{ #category : 'accessing' }
YUserMapping >> filter: aBlock [
	"aBlock gets a YTransaction and its YDeleteSet, and answers whether they are recorded."

	filter := aBlock
]

{ #category : 'initialization' }
YUserMapping >> initialize [

	super initialize.
	filter := [ true ].
	missed := YDeleteSet new
]

{ #category : 'accessing' }
YUserMapping >> label [

	^ label
]

{ #category : 'accessing' }
YUserMapping >> label: aString [

	label := aString
]

{ #category : 'writing' }
YUserMapping >> miss: aDeleteSet [

	missed addAll: aDeleteSet.
	missed compact
]

{ #category : 'accessing' }
YUserMapping >> record [

	^ record
]

{ #category : 'accessing' }
YUserMapping >> record: aRecord [

	record := aRecord
]

{ #category : 'writing' }
YUserMapping >> writeMissed [

	missed isEmpty ifTrue: [ ^ self ].
	record addDeletions: missed.
	missed := YDeleteSet new
]
