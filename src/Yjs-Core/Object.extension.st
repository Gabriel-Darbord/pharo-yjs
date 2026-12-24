Extension { #name : 'Object' }

{ #category : '*Yjs-Core' }
Object >> acceptYjsVisitor: aVisitor [
	"Tell aVisitor what I am as a value of a shared document. See YValue."

	^ aVisitor visitOther: self
]

{ #category : '*Yjs-Core' }
Object >> asYjsContent [
	"Answer the YContent that holds me as an element of a shared type."

	^ YContentAny value: (YValue from: self)
]

{ #category : '*Yjs-Core' }
Object >> asYjsCopy [
	"Answer what the copy of a shared type holds in my place: a value never changes, a shared type can stand in one place only."

	^ self
]

{ #category : '*Yjs-Core' }
Object >> asYjsPlainValue [
	"Answer me as a value that belongs to no document. Only a shared type is something else."

	^ self
]

{ #category : '*Yjs-Core' }
Object >> asYjsTextContent [
	"Answer the content for me as one element of a text."

	^ YContentEmbed value: (YValue jsonFrom: self)
]

{ #category : '*Yjs-Core' }
Object >> claimYjsPlaceIn: aSet [
	"I am going into a shared document. A value can stand in many places. What can stand in one place only notes itself in aSet, and refuses when it is there already."

	
]
