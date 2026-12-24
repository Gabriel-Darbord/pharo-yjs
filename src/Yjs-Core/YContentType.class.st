"
I hold a shared type inside another one.
"
Class {
	#name : 'YContentType',
	#superclass : 'YContent',
	#instVars : [
		'type'
	],
	#category : 'Yjs-Core-Contents',
	#package : 'Yjs-Core',
	#tag : 'Contents'
}

{ #category : 'instance creation' }
YContentType class >> type: aType [

	^ self new setType: aType
]

{ #category : 'integration' }
YContentType >> collectIn: aStore [

	type collectItemsIn: aStore
]

{ #category : 'integration' }
YContentType >> delete: anItem in: aTransaction [
	"An item that was deleted before may now be joined with its neighbours."

	anItem isDeleted ifFalse: [ ^ anItem deleteIn: aTransaction ].
	(aTransaction adds: anItem) ifFalse: [ aTransaction mergeLater: anItem ]
]

{ #category : 'integration' }
YContentType >> deleteIn: aTransaction [
	"Whatever is in the type goes with it."

	type itemsDo: [ :item | self delete: item in: aTransaction ].
	type entries valuesDo: [ :item | self delete: item in: aTransaction ].
	aTransaction forgetChangesOf: type
]

{ #category : 'integration' }
YContentType >> integrateItem: anItem in: aTransaction [

	type integrateInto: aTransaction document item: anItem
]

{ #category : 'obfuscating' }
YContentType >> obfuscateWith: anObfuscator [

	anObfuscator hidesNodeNames ifTrue: [ type obfuscateWith: anObfuscator ]
]

{ #category : 'copying' }
YContentType >> postCopy [
	"The copy holds an empty type: what is in mine is copied item by item when an undo brings it back."

	super postCopy.
	type := type copyEmptyType
]

{ #category : 'accessing' }
YContentType >> ref [

	^ 7
]

{ #category : 'initialization' }
YContentType >> setType: aType [

	type := aType
]

{ #category : 'accessing' }
YContentType >> type [

	^ type
]

{ #category : 'accessing' }
YContentType >> values [

	^ { type }
]

{ #category : 'writing' }
YContentType >> writeOn: anEncoder from: offset [

	type writeOn: anEncoder
]
