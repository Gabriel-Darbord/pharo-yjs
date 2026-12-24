"
I write the parts of an update. A struct and a delete set tell me what they consist of, and my subclasses decide how the bytes look: version 1 of the format or version 2.

`rest` takes what both versions write in the same way.

`contents` answers the bytes.
"
Class {
	#name : 'YUpdateEncoder',
	#superclass : 'Object',
	#instVars : [
		'rest'
	],
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'instance creation' }
YUpdateEncoder class >> streamContents: aBlock [
	"Answer the bytes that aBlock writes on a new instance of me."

	| encoder |
	encoder := self new.
	aBlock value: encoder.
	^ encoder contents
]

{ #category : 'accessing' }
YUpdateEncoder >> contents [

	self subclassResponsibility
]

{ #category : 'initialization' }
YUpdateEncoder >> initialize [

	super initialize.
	rest := YWriter new
]

{ #category : 'writing deletions' }
YUpdateEncoder >> resetDeleteClock [
	"The deletions of another client begin."

	
]

{ #category : 'writing' }
YUpdateEncoder >> writeAny: aValue [

	rest writeAny: aValue
]

{ #category : 'writing' }
YUpdateEncoder >> writeBytes: aByteArray [

	rest writeBytes: aByteArray
]

{ #category : 'writing' }
YUpdateEncoder >> writeClient: anInteger [

	self subclassResponsibility
]

{ #category : 'writing deletions' }
YUpdateEncoder >> writeDeleteClock: aClock length: aLength [
	"Write one range of deleted elements."

	self subclassResponsibility
]

{ #category : 'writing' }
YUpdateEncoder >> writeInfo: aByte [

	self subclassResponsibility
]

{ #category : 'writing' }
YUpdateEncoder >> writeJson: aValue [

	self subclassResponsibility
]

{ #category : 'writing' }
YUpdateEncoder >> writeKey: aString [
	"Write the name of an attribute."

	self subclassResponsibility
]

{ #category : 'writing' }
YUpdateEncoder >> writeLeftId: anId [

	self subclassResponsibility
]

{ #category : 'writing' }
YUpdateEncoder >> writeLength: anInteger [

	self subclassResponsibility
]

{ #category : 'writing' }
YUpdateEncoder >> writeName: aString [
	"Write a text given as characters."

	self writeUnits: (YUtf16 unitsFrom: aString)
]

{ #category : 'writing' }
YUpdateEncoder >> writeParentIsRoot: aBoolean [

	self subclassResponsibility
]

{ #category : 'writing' }
YUpdateEncoder >> writeRightId: anId [

	self subclassResponsibility
]

{ #category : 'writing' }
YUpdateEncoder >> writeTypeRef: anInteger [

	self subclassResponsibility
]

{ #category : 'writing' }
YUpdateEncoder >> writeUint: anInteger [
	"Write a number that both versions write in the same way."

	rest writeUint: anInteger
]

{ #category : 'writing' }
YUpdateEncoder >> writeUnits: units [
	"Write a text given as UTF-16 code units."

	self subclassResponsibility
]
