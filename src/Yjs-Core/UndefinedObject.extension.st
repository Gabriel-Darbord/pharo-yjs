Extension { #name : 'UndefinedObject' }

{ #category : '*Yjs-Core' }
UndefinedObject >> acceptYjsVisitor: aVisitor [

	^ aVisitor visitNil
]
