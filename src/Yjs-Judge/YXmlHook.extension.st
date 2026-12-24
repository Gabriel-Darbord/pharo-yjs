Extension { #name : 'YXmlHook' }

{ #category : '*Yjs-Judge' }
YXmlHook >> encodeForJudge: anEncoder [

	^ anEncoder kind: 'hook' name: hookName value: (anEncoder encodeEntries: self asDictionary)
]
