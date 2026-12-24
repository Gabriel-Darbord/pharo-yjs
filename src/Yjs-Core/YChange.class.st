"
I tell what changed in one shared type during a transaction: whether its list did, and which of its keys.
"
Class {
	#name : 'YChange',
	#superclass : 'Object',
	#instVars : [
		'isListChanged',
		'keys'
	],
	#category : 'Yjs-Core-Document',
	#package : 'Yjs-Core',
	#tag : 'Document'
}

{ #category : 'adding' }
YChange >> add: aString [
	"Note that the key aString changed, or with nil that the list did."

	aString ifNil: [ ^ isListChanged := true ].
	keys ifNil: [ keys := OrderedCollection new: 2 ].
	(keys includes: aString) ifFalse: [ keys add: aString ]
]

{ #category : 'initialization' }
YChange >> initialize [

	super initialize.
	isListChanged := false
]

{ #category : 'testing' }
YChange >> isListChanged [

	^ isListChanged
]

{ #category : 'accessing' }
YChange >> keys [
	"Answer the keys that changed, in the order of their first change."

	^ keys ifNil: [ #(  ) ]
]
