Extension { #name : 'Integer' }

{ #category : '*Yjs-Core' }
Integer >> acceptYjsVisitor: aVisitor [

	^ aVisitor visitInteger: self
]
