Extension { #name : 'YMap' }

{ #category : '*Yjs-Judge' }
YMap >> encodeForJudge: anEncoder [

	^ anEncoder kind: 'map' value: (anEncoder encodeEntries: self asDictionary)
]
