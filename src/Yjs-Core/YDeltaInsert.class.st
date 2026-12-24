"
I insert `content`: a string, or a collection when the delta belongs to a list, or one embedded object of a text.
"
Class {
	#name : 'YDeltaInsert',
	#superclass : 'YDeltaOperation',
	#instVars : [
		'content'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'instance creation' }
YDeltaInsert class >> content: anObject attributes: aDictionary [

	^ self new
		  setContent: anObject;
		  attributes: aDictionary;
		  yourself
]

{ #category : 'private' }
YDeltaInsert >> addElements: aCollection [

	content := content , aCollection
]

{ #category : 'converting' }
YDeltaInsert >> amount [

	^ content
]

{ #category : 'applying' }
YDeltaInsert >> applyAt: aPosition inUnits: aBoolean [

	(content isString and: [ content isEmpty ]) ifFalse: [ aPosition insert: content attributes: self givenAttributes ]
]

{ #category : 'accessing' }
YDeltaInsert >> content [
	"Answer the string or the object that I insert, or an Array of elements when I tell of a list."

	^ content
]

{ #category : 'testing' }
YDeltaInsert >> isInsert [

	^ true
]

{ #category : 'converting' }
YDeltaInsert >> name [

	^ 'insert'
]

{ #category : 'initialization' }
YDeltaInsert >> setContent: anObject [

	content := anObject
]
