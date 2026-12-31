@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'RCM E-Invoice Latest IRN Version'
@Metadata.ignorePropagatedAnnotations: true

define view entity ZI_EINV_RCM_IRN_VER

  as select from ZI_INVREFNUM as R

{

  key R.Bukrs,

  key R.Docno,

  key R.DocYear,

  key R.DocType,

      max( R.Version ) as LatestVersion

}

where
     (  R.DocType = 'RE' or R.DocType = 'AP' or R.DocType = 'KR' or R.DocType = 'KG'
  or R.DocType = 'CN' or R.DocType = 'DN' or R.DocType = 'C3' or R.DocType = 'D3'
  or R.DocType = 'C4' or R.DocType = 'D4' or R.DocType = 'C5' or R.DocType = 'D5' )

group by

  R.Bukrs,
  R.Docno,
  R.DocYear,
  R.DocType
