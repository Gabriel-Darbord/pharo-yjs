"
I am a line in the tree of the shared types that the inspector shows: a name or an index, and what is there.

"
Class {
	#name : 'YInspectedNode',
	#superclass : 'Object',
	#instVars : [
		'name',
		'value'
	],
	#category : 'Yjs-Tools-Inspector',
	#package : 'Yjs-Tools',
	#tag : 'Inspector'
}

{ #category : 'instance creation' }
YInspectedNode class >> name: anObject value: aValue [

	^ self new setName: anObject value: aValue
]

{ #category : 'instance creation' }
YInspectedNode class >> rootsOf: aDocument [
	"Answer a node for each shared type that somebody asked for by its name."

	^ aDocument critical: [
			  Array streamContents: [ :stream |
				  aDocument roots keysAndValuesDo: [ :name :type | stream nextPut: (self name: name value: type) ] ] ]
]

{ #category : 'presenters' }
YInspectedNode class >> treeOf: aCollection to: aBuilder [
	"Answer a table with the nodes in aCollection, which open to show what is in them."

	^ aBuilder newTreeTable
		  beResizable;
		  addColumn: (SpStringTableColumn title: 'Name' evaluated: [ :each | each name displayString ]);
		  addColumn: (SpStringTableColumn title: 'Kind' evaluated: [ :each | each kind ]);
		  addColumn: (SpStringTableColumn title: 'Value' evaluated: [ :each | each text ]);
		  children: [ :each | each children ];
		  roots: aCollection;
		  yourself
]

{ #category : 'accessing' }
YInspectedNode >> children [
	"Answer a node for each part of a shared type."

	self isType ifFalse: [ ^ #(  ) ].
	^ value inspectedYjsParts collect: [ :each | self class name: each key value: each value ]
]

{ #category : 'testing' }
YInspectedNode >> isType [

	^ value isKindOf: YType
]

{ #category : 'accessing' }
YInspectedNode >> kind [
	"Answer the class of a shared type. Other values say what they are when they are printed."

	^ self isType
		  ifTrue: [ value class name ]
		  ifFalse: [ '' ]
]

{ #category : 'accessing' }
YInspectedNode >> name [

	^ name
]

{ #category : 'initialization' }
YInspectedNode >> setName: anObject value: aValue [

	name := anObject.
	value := aValue
]

{ #category : 'accessing' }
YInspectedNode >> text [
	"Answer a line that is not too long."

	| line |
	line := self isType
		        ifTrue: [ value printString ]
		        ifFalse: [ value displayString ].
	^ (line withLineEndings: ' ') truncateWithElipsisTo: 200
]

{ #category : 'accessing' }
YInspectedNode >> value [

	^ value
]
