Extension { #name : 'SequenceableCollection' }

{ #category : '*Yjs-Core' }
SequenceableCollection >> acceptYjsVisitor: aVisitor [

	^ aVisitor visitArray: self
]
